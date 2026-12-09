using System.Reflection;

namespace Dogfight.Architecture.Tests;

public sealed class ScaffoldTests
{
    [Fact]
    [Trait("Story", "US-0.1")]
    public void DomainAssembly_WhenInspected_ReferencesOnlyPlatformAssemblies()
    {
        var references = Assembly.Load("Dogfight.Domain").GetReferencedAssemblies();

        Assert.All(references, reference => Assert.StartsWith("System", reference.Name));
    }
}
