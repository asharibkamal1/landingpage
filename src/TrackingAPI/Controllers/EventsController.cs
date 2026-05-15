using Microsoft.AspNetCore.Mvc;
using SharedLibrary.DTOs;
using TrackingAPI.Services;

namespace TrackingAPI.Controllers;

[ApiController]
[Route("api/v1/events")]
public class EventsController : ControllerBase
{
    private readonly IEventIngestionService _eventIngestionService;

    public EventsController(IEventIngestionService eventIngestionService)
    {
        _eventIngestionService = eventIngestionService;
    }

    [HttpPost("batch")]
    public async Task<IActionResult> IngestBatch([FromBody] EventBatchRequest request, CancellationToken cancellationToken)
    {
        if (request?.Events == null || request.Events.Count == 0)
            return BadRequest("No events provided.");

        await _eventIngestionService.IngestBatchAsync(request, HttpContext, cancellationToken);
        return Accepted();
    }
}
