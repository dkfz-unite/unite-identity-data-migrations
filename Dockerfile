# syntax=docker/dockerfile:1

FROM mcr.microsoft.com/dotnet/aspnet:11.0 AS base
WORKDIR /app

FROM mcr.microsoft.com/dotnet/sdk:11.0 AS restore
ARG USER
WORKDIR /src
COPY ["Unite.Identity.Data.Migrations/Unite.Identity.Data.Migrations.csproj", "Unite.Identity.Data.Migrations/"]
RUN --mount=type=secret,id=github_token \
    dotnet nuget add source https://nuget.pkg.github.com/dkfz-unite/index.json -n github -u ${USER} -p "$(cat /run/secrets/github_token)" --store-password-in-clear-text \
    && dotnet restore "Unite.Identity.Data.Migrations/Unite.Identity.Data.Migrations.csproj" \
    && dotnet nuget remove source github

FROM restore AS build
COPY . .
WORKDIR "/src/Unite.Identity.Data.Migrations"
RUN --mount=type=secret,id=github_token \
    dotnet nuget add source https://nuget.pkg.github.com/dkfz-unite/index.json -n github -u ${USER} -p "$(cat /run/secrets/github_token)" --store-password-in-clear-text \
    && dotnet build "Unite.Identity.Data.Migrations.csproj" -c Release \
    && dotnet nuget remove source github

FROM build AS publish
RUN dotnet publish --no-build "Unite.Identity.Data.Migrations.csproj" -c Release -o /app/publish

FROM base AS final
WORKDIR /app
COPY --from=publish /app/publish .
ENTRYPOINT ["dotnet", "Unite.Identity.Data.Migrations.dll"]
