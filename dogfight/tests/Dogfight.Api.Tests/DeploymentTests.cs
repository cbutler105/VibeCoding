using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace Dogfight.Api.Tests;

public sealed class DeploymentTests
{
    [Fact]
    [Trait("Story", "US-0.3")]
    public async Task Health_WhenCalledAnonymously_ReturnsOnlyLiveness()
    {
        await using var application = new WebApplicationFactory<Program>();
        using var client = application.CreateClient();

        using var response = await client.GetAsync("/health", TestContext.Current.CancellationToken);
        var health = await response.Content.ReadFromJsonAsync<Dictionary<string, string>>(
            TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.NotNull(health);
        Assert.Equal("Healthy", health["status"]);
        Assert.Single(health);
    }
}
