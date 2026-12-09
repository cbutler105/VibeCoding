using System.Net;
using Microsoft.AspNetCore.Mvc.Testing;

namespace Dogfight.Api.Tests;

public sealed class ScaffoldTests
{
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
