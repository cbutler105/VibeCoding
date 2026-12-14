using System.Text.RegularExpressions;
using Dogfight.Infrastructure;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Testcontainers.MsSql;

namespace Dogfight.Api.Tests;

public sealed class MigrationTests
{
    [Fact]
    [Trait("Story", "US-0.3")]
    public async Task ReviewedMigration_WhenAppliedTwice_RecordsEachMigrationOnce()
    {
        var cancellationToken = TestContext.Current.CancellationToken;
        await using var sql = new MsSqlBuilder("mcr.microsoft.com/mssql/server:2022-latest")
            .Build();
        await sql.StartAsync(cancellationToken);
        await using var connection = new SqlConnection(sql.GetConnectionString());
        await connection.OpenAsync(cancellationToken);
        await using (var create = new SqlCommand("CREATE DATABASE dogfight;", connection))
        {
            await create.ExecuteNonQueryAsync(cancellationToken);
        }

        await connection.ChangeDatabaseAsync("dogfight", cancellationToken);
        var script = await File.ReadAllTextAsync(
            Path.Combine(AppContext.BaseDirectory, "database.sql"), cancellationToken);
        await using var context = new DogfightDbContextFactory().CreateDbContext([]);
        var generated = context.GetService<IMigrator>().GenerateScript(
            options: MigrationsSqlGenerationOptions.Idempotent);
        Assert.Equal(script.Replace("\r\n", "\n"), generated.Replace("\r\n", "\n"));
        Assert.False(context.Database.HasPendingModelChanges());
        var batches = Regex.Split(script, @"^\s*GO\s*$", RegexOptions.Multiline | RegexOptions.IgnoreCase);
        for (var iteration = 0; iteration < 2; iteration++)
        {
            foreach (var batch in batches.Where(batch => !string.IsNullOrWhiteSpace(batch)))
            {
                await using var command = new SqlCommand(batch, connection);
                await command.ExecuteNonQueryAsync(cancellationToken);
            }
        }

        await using var count = new SqlCommand("SELECT COUNT(*) FROM [__EFMigrationsHistory];", connection);
        Assert.Equal(context.Database.GetMigrations().Count(), (int)(await count.ExecuteScalarAsync(cancellationToken))!);
    }
}
