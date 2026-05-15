namespace SharedLibrary.DTOs;

public sealed class EventBatchRequest
{
    public Guid SessionId { get; set; }
    public List<EventTrackingDto> Events { get; set; } = new();
}

public sealed class EventTrackingDto
{
    public string EventType { get; set; } = string.Empty;
    public DateTime EventTime { get; set; }
    public string? EventValue { get; set; }
    public int? DurationSeconds { get; set; }
    public decimal? ScrollDepth { get; set; }
    public string? PageUrl { get; set; }
    public string? ExtraJson { get; set; }
    public string? DedupeKey { get; set; }
}
