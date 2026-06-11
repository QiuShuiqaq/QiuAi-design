!include "MUI2.nsh"

!ifndef STAGE_DIR
  !error "STAGE_DIR is required"
!endif

!ifndef OUTPUT_FILE
  !error "OUTPUT_FILE is required"
!endif

!ifndef APP_VERSION
  !define APP_VERSION "0.0.0"
!endif

!define APP_NAME "QiuAi-design"
!define APP_PUBLISHER "QiuAi-design"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\QiuAi-design"
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Launch QiuAi-design now"
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchInstalledApp

Unicode True
Name "${APP_NAME}"
OutFile "${OUTPUT_FILE}"
InstallDir "$LOCALAPPDATA\QiuAi-design"
InstallDirRegKey HKCU "${UNINSTALL_KEY}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID lzma

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "SimpChinese"

Function .onInit
  SetShellVarContext current
FunctionEnd

Function LaunchInstalledApp
  Exec '"$INSTDIR\Launch-QiuAi-design.cmd"'
FunctionEnd

Section "Install"
  IfFileExists "$EXEDIR\payload\venv\Scripts\invokeai-web.exe" +3 0
  MessageBox MB_ICONSTOP "Offline payload was not found next to the installer." /SD IDOK
  Abort

  SetOutPath "$INSTDIR"
  File /r "${STAGE_DIR}\*"

  ExecWait '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "$INSTDIR\support\Install-QiuAiDesign.ps1" -Mode offline -InstallDir "$INSTDIR" -PayloadRoot "$EXEDIR\payload"' $0
  StrCmp $0 0 +3
  MessageBox MB_ICONSTOP "QiuAi-design offline installation failed."
  Abort

  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\QiuAi-design"
  CreateShortCut "$DESKTOP\QiuAi-design.lnk" "$INSTDIR\Launch-QiuAi-design.cmd"
  CreateShortCut "$SMPROGRAMS\QiuAi-design\QiuAi-design.lnk" "$INSTDIR\Launch-QiuAi-design.cmd"
  CreateShortCut "$SMPROGRAMS\QiuAi-design\Stop QiuAi-design.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-ExecutionPolicy Bypass -File "$INSTDIR\support\Stop-QiuAi-design.ps1"'
  CreateShortCut "$SMPROGRAMS\QiuAi-design\Uninstall QiuAi-design.lnk" "$INSTDIR\Uninstall.exe"

  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  ExecWait '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "$INSTDIR\support\Stop-QiuAi-design.ps1"'
  Delete "$DESKTOP\QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\Stop QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\Uninstall QiuAi-design.lnk"
  RMDir "$SMPROGRAMS\QiuAi-design"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
SectionEnd
