using System.Net;
using Microsoft.AspNetCore.Mvc.Testing;

namespace Dogfight.Api.Tests;

public sealed class ScaffoldTests
{
    [Fact]
    [Trait("Story", "US-0.3")]
    public async Task HealthCheck_WhenStarted_ReturnsSuccess()
    {
        await using var application = new WebApplicationFactory<Program>();
        using var client = application.CreateClient();

        using var response = await client.GetAsync("/healthz", TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    [Trait("Story", "US-0.1")]
    public async Task EmptyApi_WhenStarted_HasNoBusinessEndpoints()
    {
        await using var application = new WebApplicationFactory<Program>();
        using var client = application.CreateClient();

        using var response = await client.GetAsync("/", TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }
}
