$ErrorActionPreference = 'Stop'

$envFile = Join-Path $PSScriptRoot '..\..\.env'
if (-not (Test-Path -LiteralPath $envFile)) {
  throw "Missing shared environment file: $envFile"
}

$values = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') {
    $name = $matches[1]
    $value = $matches[2]
    if ($value.Length -ge 2 -and
        (($value.StartsWith('"') -and $value.EndsWith('"')) -or
         ($value.StartsWith("'") -and $value.EndsWith("'")))) {
      $value = $value.Substring(1, $value.Length - 2)
    } elseif ($name -in 'APP_ENV', 'APP_THEME' -and $value -match '^(.*?)\s+#.*$') {
      $value = $matches[1].TrimEnd()
    }
    $values[$name] = $value
  }
}

$flutterArgs = @($args)
$apiBaseUrl = $values['API_BASE_URL']
if ($flutterArgs.Count -ge 2 -and $flutterArgs[0] -eq '--api-base-url') {
  $apiBaseUrl = $flutterArgs[1]
  $flutterArgs = @($flutterArgs | Select-Object -Skip 2)
}

$required = @{
  API_BASE_URL = $apiBaseUrl
  SUPABASE_URL = $values['SUPABASE_URL']
  SUPABASE_PUBLISHABLE_KEY = $values['SUPABASE_PUBLISHABLE_KEY']
  APP_ENV = $values['APP_ENV']
}
foreach ($name in $required.Keys) {
  if ([string]::IsNullOrWhiteSpace([string]$required[$name])) {
    throw "Missing $name in the shared workspace .env file."
  }
}

$defines = @(
  "--dart-define=API_BASE_URL=$apiBaseUrl",
  "--dart-define=SUPABASE_URL=$($values['SUPABASE_URL'])",
  "--dart-define=SUPABASE_PUBLISHABLE_KEY=$($values['SUPABASE_PUBLISHABLE_KEY'])",
  "--dart-define=APP_ENV=$($values['APP_ENV'])"
)
# Optional: the colour theme (v1, v2...). Without it the app uses its standard theme.
if (-not [string]::IsNullOrWhiteSpace([string]$values['APP_THEME'])) {
  $defines += "--dart-define=APP_THEME=$($values['APP_THEME'])"
}

& flutter @flutterArgs @defines
exit $LASTEXITCODE
