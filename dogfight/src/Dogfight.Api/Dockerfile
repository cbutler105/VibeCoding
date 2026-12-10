FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY Directory.Build.props ./
COPY src/Dogfight.Domain/ src/Dogfight.Domain/
COPY src/Dogfight.Application/ src/Dogfight.Application/
COPY src/Dogfight.Infrastructure/ src/Dogfight.Infrastructure/
COPY src/Dogfight.Api/ src/Dogfight.Api/
RUN dotnet restore src/Dogfight.Api/Dogfight.Api.csproj --locked-mode \
    && dotnet publish src/Dogfight.Api/Dogfight.Api.csproj -c Release --no-restore -o /app /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
USER $APP_UID
EXPOSE 8080
ENTRYPOINT ["dotnet", "Dogfight.Api.dll"]
