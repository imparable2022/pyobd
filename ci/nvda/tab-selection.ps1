param([long]$Handle)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]$Handle)
$condition = [System.Windows.Automation.PropertyCondition]::new(
    [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
    [System.Windows.Automation.ControlType]::TabItem
)
$tabs = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $condition)
$result = @{}
foreach ($tab in $tabs) {
    $name = $tab.Current.Name
    if ($name -notin @('Overview', 'Dashboard')) { continue }
    if ($result.ContainsKey($name)) { throw "Duplicate tab: $name" }
    $pattern = $tab.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    $result[$name] = @{ focused = $tab.Current.HasKeyboardFocus; selected = $pattern.Current.IsSelected }
}
if ($result.Count -ne 2) { throw 'Both expected tab items must be present in Windows UI Automation.' }
$result | ConvertTo-Json -Compress
