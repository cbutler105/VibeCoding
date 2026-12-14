using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Dogfight.Infrastructure;

public sealed class DogfightDbContext(DbContextOptions<DogfightDbContext> options) : DbContext(options);

public sealed class DogfightDbContextFactory : IDesignTimeDbContextFactory<DogfightDbContext>
{
    public DogfightDbContext CreateDbContext(string[] args)
    {
        var connection = Environment.GetEnvironmentVariable("ConnectionStrings__Dogfight")
            ?? "Server=localhost;Database=dogfight;Authentication=Active Directory Default;Encrypt=True;TrustServerCertificate=False;";
        return new DogfightDbContext(new DbContextOptionsBuilder<DogfightDbContext>()
            .UseSqlServer(connection)
            .Options);
    }
}
