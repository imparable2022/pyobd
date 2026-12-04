*** Settings ***
Library    NvdaLib.py
Library    PyobdNvdaTests.py
Test Setup    Start NVDA    standard-dontShowWelcomeDialog.ini
Test Teardown    Close Test
Force Tags    pyobd    nvda

*** Keywords ***
Close Test
    Run Keyword And Ignore Error    Stop Demo
    Run Keyword And Ignore Error    Dump Speech To Log
    Quit NVDA

*** Test Cases ***
Diagnostic rows are spoken during keyboard navigation
    Start Demo
    Read Two Diagnostic Rows

Freeze Frame rows include values and units during keyboard navigation
    Start Demo    Freeze Frame
    Read Freeze Frame Rows

Readiness monitors and cylinder results are spoken on two keyboard tabs
    Start Demo    Readiness
    Read Readiness And Misfire

Live Data reads changing values and keeps focus through selection and favorite
    [Tags]    live-data
    Start Demo    Live Data
    Read Live Sensor And Controls
