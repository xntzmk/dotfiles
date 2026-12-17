oh-my-posh init pwsh --config (Join-Path $PSScriptRoot 'catppuccin-mocha.omp.json') --eval | Invoke-Expression


$smartTabHandler = {
  # 尝试执行右箭头的历史填充功能
  $line = $null
  $cursor = $null
  [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
  [Microsoft.PowerShell.PSConsoleReadLine]::AcceptSuggestion()

  # 检查命令是否变化（历史填充是否生效）
  $newLine = $null
  $newCursor = $null
  [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$newLine, [ref]$newCursor)
    
  # 如果命令未变化（没有历史建议），则执行 Tab 补全
  if ($line -eq $newLine) {
    [Microsoft.PowerShell.PSConsoleReadLine]::TabCompleteNext()
  }
}

# 设置智能 Tab 处理
Set-PSReadLineKeyHandler -Key Tab -ScriptBlock $smartTabHandler

Set-Alias -Name d -Value nr
Set-Alias -Name ql -Value qodercli
Set-Alias -Name n -Value nvim

# Ctrl+G 打开 LazyGit，退出后刷新提示符并保留当前输入。
Set-PSReadLineKeyHandler -Chord 'Ctrl+g' -BriefDescription 'LazyGit' -ScriptBlock {
  lazygit
  [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
}

# git: resolve branch for a commit sha (git log --all --source)
function gn {
  if (-not $args) {
    Write-Host 'Usage: gn <sha> [git log options]' -ForegroundColor DarkYellow
    return
  }

  $sha = $args[0]
  $options = @($args | Select-Object -Skip 1)

  $fullSha = "$(git rev-parse --verify --quiet "$sha^{commit}")".Trim()
  if (-not $fullSha) {
    Write-Host "unknown revision '$sha'" -ForegroundColor Red
    return
  }

  # 遍历所有 ref 时 git 会记录"第一个走到该提交的 ref"，比 git name-rev 稳，不会被发布分支抢
  $hit = git log --all --source --format='%H%x09%S' --no-color @options 2>$null |
  Where-Object { $_.StartsWith("$fullSha`t") } |
  Select-Object -First 1

  if (-not $hit) {
    Write-Host 'undefined' -ForegroundColor DarkYellow
    return
  }

  $ref = (($hit -split "`t", 2)[1] -split '\s+', 2)[0]
  $ref = $ref -replace '^refs/', ''
  $ref = $ref -replace '^remotes/[^/]+/', ''
  $ref = $ref -replace '^heads/', ''
  $ref
}

# yazi 预览依赖 file(1) 探测 MIME，指向 Git 自带的 file.exe
$env:YAZI_FILE_ONE = 'C:\Program Files\Git\usr\bin\file.exe'


# Catppuccin Mocha
$mochaSelection = $PSStyle.Foreground.FromRgb(0xCDD6F4) + $PSStyle.Background.FromRgb(0x585B70)
Set-PSReadLineOption -Colors @{
  ContinuationPrompt     = '#BAC2DE'
  Emphasis               = '#89B4FA'
  Selection              = $mochaSelection
  InlinePrediction       = '#9399B2'
  ListPrediction         = '#CBA6F7'
  ListPredictionSelected = $mochaSelection
  ListPredictionTooltip  = '#9399B2'
  Command                = '#89B4FA'
  Comment                = '#9399B2'
  Default                = '#CDD6F4'
  Error                  = '#F38BA8'
  Keyword                = '#CBA6F7'
  Member                 = '#94E2D5'
  Number                 = '#FAB387'
  Operator               = '#89DCEB'
  Parameter              = '#B4BEFE'
  String                 = '#A6E3A1'
  Type                   = '#F9E2AF'
  Variable               = '#F5C2E7'
}

$PSStyle.Formatting.Debug = $PSStyle.Foreground.FromRgb(0x89DCEB)
$PSStyle.Formatting.Error = $PSStyle.Foreground.FromRgb(0xF38BA8)
$PSStyle.Formatting.ErrorAccent = $PSStyle.Foreground.FromRgb(0x89B4FA)
$PSStyle.Formatting.FormatAccent = $PSStyle.Foreground.FromRgb(0x89B4FA)
$PSStyle.Formatting.TableHeader = $PSStyle.Foreground.FromRgb(0xBAC2DE)
$PSStyle.Formatting.Verbose = $PSStyle.Foreground.FromRgb(0x9399B2)
$PSStyle.Formatting.Warning = $PSStyle.Foreground.FromRgb(0xF9E2AF)
$PSStyle.Formatting.CustomTableHeaderLabel = $PSStyle.Formatting.TableHeader + $PSStyle.Italic
$PSStyle.Formatting.FeedbackName = $PSStyle.Formatting.Warning
$PSStyle.Formatting.FeedbackText = $PSStyle.Foreground.FromRgb(0x9399B2)
$PSStyle.Formatting.FeedbackAction = $PSStyle.Formatting.ErrorAccent
$PSStyle.FileInfo.Directory = $PSStyle.Formatting.ErrorAccent + $PSStyle.Bold
$PSStyle.FileInfo.SymbolicLink = $PSStyle.Formatting.FormatAccent
$PSStyle.FileInfo.Executable = $PSStyle.Foreground.FromRgb(0xA6E3A1)
$PSStyle.Progress.Style = $PSStyle.Formatting.ErrorAccent

# Zoxide 最后包装 Oh My Posh 的 prompt。重载配置时，旧钩子可能已被替换。
if ($function:prompt -notmatch '__zoxide_hook') {
  $global:__zoxide_hooked = 0
}
Invoke-Expression (& { (zoxide init powershell | Out-String) })
