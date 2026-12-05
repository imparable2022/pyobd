param([long]$Handle, [switch]$DiagnoseContainer)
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
    $name = $tab.Current.Name -replace ', (Selected|Seleccionada)
    if ($name -notin @('Overview', 'Dashboard')) { continue }
    if ($result.ContainsKey($name)) { throw "Duplicate tab: $name" }
    $pattern = $tab.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    $result[$name] = @{ focused = $tab.Current.HasKeyboardFocus; selected = $pattern.Current.IsSelected }
}
if ($result.Count -ne 2) {
    $walker = [System.Windows.Automation.TreeWalker]::RawViewWalker
    $node = [System.Windows.Automation.AutomationElement]::FocusedElement
    $chain = @()
    for ($depth = 0; $node -and $depth -lt 8; $depth++) {
        $children = @()
        $child = $walker.GetFirstChild($node)
        for ($i = 0; $child -and $i -lt 12; $i++) {
            $children += "$($child.Current.ControlType.ProgrammaticName):$($child.Current.Name)"
            $child = $walker.GetNextSibling($child)
        }
        $chain += "$($node.Current.ControlType.ProgrammaticName):$($node.Current.Name) [$($children -join ', ')]"
        $node = $walker.GetParent($node)
    }
    $matched = $tabs | ForEach-Object { $_.Current.Name }
    throw "Both tab items must be discoverable from the window. Matched: $($matched -join ', '); focus ancestry: $($chain -join ' -> ')"
}
if ($DiagnoseContainer) {
    $active = [System.Windows.Automation.AutomationElement]::FocusedElement
    $item = $active.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    $container = $item.Current.SelectionContainer
    "selection-container: $($container.Current.Name)"
    foreach ($property in [System.Windows.Automation.AutomationElementIdentifiers].GetFields([Reflection.BindingFlags]'Public,Static')) {
        $id = $property.GetValue($null)
        if ($id -isnot [System.Windows.Automation.AutomationProperty]) { continue }
        try {
            $request = [System.Windows.Automation.CacheRequest]::new()
            $request.TreeScope = [System.Windows.Automation.TreeScope]::Element
            $request.Add($id)
            $cached = $container.GetUpdatedCache($request)
            $null = $cached.GetCachedPropertyValue($id, $true)
            "OK $($property.Name)"
        } catch {
            "ERROR $($property.Name): $($_.Exception.Message)"
        }
    }
} else {
    $result | ConvertTo-Json -Compress
}
, ''
    if ($name -notin @('Overview', 'Dashboard')) { continue }
    if ($result.ContainsKey($name)) { throw "Duplicate tab: $name" }
    $pattern = $tab.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    $result[$name] = @{ focused = $tab.Current.HasKeyboardFocus; selected = $pattern.Current.IsSelected }
}
if ($result.Count -ne 2) {
    $walker = [System.Windows.Automation.TreeWalker]::RawViewWalker
    $node = [System.Windows.Automation.AutomationElement]::FocusedElement
    $chain = @()
    for ($depth = 0; $node -and $depth -lt 8; $depth++) {
        $children = @()
        $child = $walker.GetFirstChild($node)
        for ($i = 0; $child -and $i -lt 12; $i++) {
            $children += "$($child.Current.ControlType.ProgrammaticName):$($child.Current.Name)"
            $child = $walker.GetNextSibling($child)
        }
        $chain += "$($node.Current.ControlType.ProgrammaticName):$($node.Current.Name) [$($children -join ', ')]"
        $node = $walker.GetParent($node)
    }
    $matched = $tabs | ForEach-Object { $_.Current.Name }
    throw "Both tab items must be discoverable from the window. Matched: $($matched -join ', '); focus ancestry: $($chain -join ' -> ')"
}
if ($DiagnoseContainer) {
    $active = [System.Windows.Automation.AutomationElement]::FocusedElement
    $item = $active.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    $container = $item.Current.SelectionContainer
    "selection-container: $($container.Current.Name)"
    foreach ($property in [System.Windows.Automation.AutomationElementIdentifiers].GetFields([Reflection.BindingFlags]'Public,Static')) {
        $id = $property.GetValue($null)
        if ($id -isnot [System.Windows.Automation.AutomationProperty]) { continue }
        try {
            $request = [System.Windows.Automation.CacheRequest]::new()
            $request.TreeScope = [System.Windows.Automation.TreeScope]::Element
            $request.Add($id)
            $cached = $container.GetUpdatedCache($request)
            $null = $cached.GetCachedPropertyValue($id, $true)
            "OK $($property.Name)"
        } catch {
            "ERROR $($property.Name): $($_.Exception.Message)"
        }
    }
} else {
    $result | ConvertTo-Json -Compress
}
