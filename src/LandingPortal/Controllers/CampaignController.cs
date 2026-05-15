using Microsoft.AspNetCore.Mvc;

namespace LandingPortal.Controllers;

[Route("campaign")]
public class CampaignController : Controller
{
    [HttpGet("tax-awareness")]
    public IActionResult TaxAwareness() => View("TaxAwareness");

    [HttpGet("filer-benefits")]
    public IActionResult FilerBenefits() => View("FilerBenefits");

    [HttpGet("deadline-reminder")]
    public IActionResult DeadlineReminder() => View("DeadlineReminder");

    [HttpGet("withholding-calculator")]
    public IActionResult WithholdingCalculator() => View("WithholdingCalculator");
}
