[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Server,
    [Parameter(Mandatory)][string]$IdentityFile,
    [string]$UserName = 'root',
    [ValidateRange(1,65535)][int]$Port = 22,
    [string]$SiteUrl = 'https://beibeihk.github.io/myblog'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
Set-Location -LiteralPath $repo
if ($Server -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*$' -or $UserName -notmatch '^[a-z_][a-z0-9_-]*$') { throw 'Invalid SSH destination' }
if (!(Test-Path -LiteralPath $IdentityFile -PathType Leaf)) { throw 'SSH identity file not found' }
$uri = [uri]$SiteUrl
if ($uri.Scheme -notin @('http','https') -or $uri.AbsolutePath.TrimEnd('/') -ne '/myblog' -or $uri.Query -or $uri.Fragment -or $uri.UserInfo) { throw 'SiteUrl must end with /myblog and contain no credentials, query, or fragment' }
$head = (& git rev-parse --short=12 HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Cannot resolve source commit' }
$release = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + $head
$work = Join-Path $repo '.deploy-aliyun'
$out = Join-Path $work "$release/public"
New-Item -ItemType Directory -Force -Path $work | Out-Null
$override = Join-Path $work 'config.yml'
$config = 'url: ' + ($uri.AbsoluteUri.TrimEnd('/') | ConvertTo-Json -Compress) + "`npublic_dir: .deploy-aliyun/$release/public`n"
[IO.File]::WriteAllText($override,$config,[Text.UTF8Encoding]::new($false))
& (Join-Path $repo 'node_modules/.bin/hexo.cmd') generate --config "_config.yml,$override"
if ($LASTEXITCODE -ne 0) { throw 'Hexo build failed' }
$archive = Join-Path $work "$release.tar.gz"
& tar.exe -czf $archive -C $out .
if ($LASTEXITCODE -ne 0) { throw 'Archive creation failed' }
$sshArgs = @('-i',$IdentityFile,'-o','BatchMode=yes','-o','IdentitiesOnly=yes','-o','StrictHostKeyChecking=yes','-p',"$Port")
$scpArgs = @('-i',$IdentityFile,'-o','BatchMode=yes','-o','IdentitiesOnly=yes','-o','StrictHostKeyChecking=yes','-P',"$Port")
$destination = "${UserName}@${Server}"
& ssh.exe @sshArgs $destination 'mkdir -p /srv/huangkun-blog/uploads /etc/huangkun-blog /var/log/huangkun-blog'
if ($LASTEXITCODE -ne 0) { throw 'Cannot prepare destination' }
& scp.exe @scpArgs $archive "${destination}:/srv/huangkun-blog/uploads/$release.tar.gz"
if ($LASTEXITCODE -ne 0) { throw 'Archive upload failed' }
& scp.exe @scpArgs (Join-Path $repo 'deploy/aliyun/install-release.sh') "${destination}:/srv/huangkun-blog/install-release.sh"
if ($LASTEXITCODE -ne 0) { throw 'Installer upload failed' }
& ssh.exe @sshArgs $destination "bash /srv/huangkun-blog/install-release.sh $release /srv/huangkun-blog/uploads/$release.tar.gz"
if ($LASTEXITCODE -ne 0) { throw 'Release installation failed' }
Write-Host "Release installed: $release"
Write-Host 'Existing Nginx listener configuration is preserved. See deploy/aliyun/README.md for service setup.'
