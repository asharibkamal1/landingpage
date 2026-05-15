(function (window, document) {
  const config = window.trackingConfig || {};
  const endpoint = config.endpoint || '/api/v1/events/batch';
  const sessionId = config.sessionId;
  const queue = [];
  const dedupe = new Set();
  let maxScroll = 0;
  let startedAt = Date.now();

  function uid() {
    return `${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
  }

  function flush(useBeacon = false) {
    if (!queue.length) return;
    const batch = queue.splice(0, queue.length);
    const body = JSON.stringify({ sessionId, events: batch });
    if (useBeacon && navigator.sendBeacon) {
      const blob = new Blob([body], { type: 'application/json' });
      navigator.sendBeacon(endpoint, blob);
      return;
    }
    fetch(endpoint, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body,
      keepalive: true
    }).catch(() => {
      batch.forEach(e => queue.push(e));
    });
  }

  function trackEvent(eventType, data) {
    const dedupeKey = `${eventType}:${data?.sequence ?? uid()}`;
    if (dedupe.has(dedupeKey)) return;
    dedupe.add(dedupeKey);
    queue.push({
      eventType,
      eventTime: new Date().toISOString(),
      pageUrl: location.href,
      eventValue: data?.eventValue || null,
      durationSeconds: data?.durationSeconds || null,
      scrollDepth: data?.scrollDepth || null,
      extraJson: JSON.stringify(data || {}),
      dedupeKey
    });
    if (queue.length >= 10) flush(false);
  }

  window.trackEvent = trackEvent;

  trackEvent('page_open', { sequence: 1 });

  window.addEventListener('scroll', () => {
    const scrollTop = window.scrollY || document.documentElement.scrollTop;
    const height = document.documentElement.scrollHeight - window.innerHeight;
    const pct = height > 0 ? Math.min(100, (scrollTop / height) * 100) : 0;
    if (pct > maxScroll) {
      maxScroll = pct;
      trackEvent('scroll_progress', { scrollDepth: Number(maxScroll.toFixed(2)) });
    }
  }, { passive: true });

  document.querySelectorAll('[data-track-cta]').forEach(el => {
    el.addEventListener('click', () => {
      trackEvent('cta_click', { eventValue: el.getAttribute('data-track-cta') });
      flush(true);
    });
  });

  setInterval(() => {
    trackEvent('heartbeat', { durationSeconds: Math.floor((Date.now() - startedAt) / 1000) });
    flush(false);
  }, 10000);

  window.addEventListener('beforeunload', () => {
    trackEvent('page_close', {
      durationSeconds: Math.floor((Date.now() - startedAt) / 1000),
      scrollDepth: Number(maxScroll.toFixed(2))
    });
    flush(true);
  });
})(window, document);
