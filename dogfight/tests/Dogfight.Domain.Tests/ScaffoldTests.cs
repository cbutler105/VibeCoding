using System.Reflection;

namespace Dogfight.Domain.Tests;

public sealed class ScaffoldTests
{
    [Fact]
    [Trait("Story", "US-0.1")]
    public void DomainAssembly_WhenLoaded_HasExpectedName()
    {
        var assembly = Assembly.Load("Dogfight.Domain");

        Assert.Equal("Dogfight.Domain", assembly.GetName().Name);
    }
}
