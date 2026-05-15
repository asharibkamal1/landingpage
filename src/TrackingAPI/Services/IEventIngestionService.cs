using SharedLibrary.DTOs;

namespace TrackingAPI.Services;

public interface IEventIngestionService
{
    Task IngestBatchAsync(EventBatchRequest request, HttpContext httpContext, CancellationToken cancellationToken);
}
