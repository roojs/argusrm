!include "MUI2.nsh"
!include "LogicLib.nsh"

!define PRODUCT_NAME "Argus RM Agent"
!define PRODUCT_PUBLISHER "roojs"
!define SERVICE_NAME "argus-agent"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ArgusAgent"

!ifndef OUTFILE
  !define OUTFILE "dist-windows\ArgusAgent-Setup.exe"
!endif
!ifndef INST_SRC
  !define INST_SRC "dist-windows\Argus"
!endif
!ifndef PRODUCT_VERSION
  !define PRODUCT_VERSION "0.0.0"
!endif

Name "${PRODUCT_NAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\Argus"
RequestExecutionLevel admin
Unicode true

!ifndef MUI_ICON
  !define MUI_ICON "packaging\windows\argusrm.ico"
!endif
!ifndef MUI_UNICON
  !define MUI_UNICON "${MUI_ICON}"
!endif

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

; Run a command and write its output to install.log. The details
; window still gets the same text. nsExec::ExecToLog does not.
!macro RunLogged command
  DetailPrint '${command}'
  nsExec::ExecToStack '${command}'
  Pop $0
  Pop $1
  ${If} $1 != ""
    DetailPrint "$1"
    LogText "$1"
  ${EndIf}
  LogText '${command} exit $0'
!macroend

; Stop the service, kill tray and agent once, then rename in-use exes.
!macro StopArgusForUpgrade
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ${SERVICE_NAME}'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ArgusAgent'
  ExecWait 'taskkill /F /IM argus-tray.exe' $0
  LogText "taskkill /F /IM argus-tray.exe exit $0"
  ExecWait 'taskkill /F /IM argus-agent.exe' $0
  LogText "taskkill /F /IM argus-agent.exe exit $0"
  Sleep 500
!macroend

Function .onInit
  CreateDirectory "$INSTDIR"
  LogSet on
  LogText "${PRODUCT_NAME} ${PRODUCT_VERSION}"
FunctionEnd

Section "Argus RM Agent" SecMain
  SectionIn RO

  !insertmacro StopArgusForUpgrade
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ArgusAgent'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ${SERVICE_NAME}'
  Push "ArgusAgent"
  Call WaitServiceGone
  Push "${SERVICE_NAME}"
  Call WaitServiceGone

  Call QuarantineInstalledExes

  SetOutPath "$INSTDIR"
  File /r "${INST_SRC}\*.*"

  Delete /REBOOTOK "$INSTDIR\argus-agent.exe.old"
  Delete /REBOOTOK "$INSTDIR\argus-tray.exe.old"

  !insertmacro RunLogged '"$SYSDIR\sc.exe" create ${SERVICE_NAME} binPath= "$INSTDIR\argus-agent.exe" start= auto DisplayName= "Argus RM Agent"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" description ${SERVICE_NAME} "Argus Remote Manager agent for a managed machine"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" start ${SERVICE_NAME}'

  CreateDirectory "$SMPROGRAMS\Argus RM"
  Delete "$SMPROGRAMS\Argus RM\Register this machine.lnk"
  CreateShortCut "$SMPROGRAMS\Argus RM\Argus Agent.lnk" \
    "$INSTDIR\argus-tray.exe" "" "$INSTDIR\argus-tray.exe" 0

  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayName" "${PRODUCT_NAME}"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\argus-tray.exe"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
  WriteRegStr HKLM "${UNINST_KEY}" "Publisher" "${PRODUCT_PUBLISHER}"
  WriteRegStr HKLM "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINST_KEY}" "UninstallString" "$\"$INSTDIR\Uninstall.exe$\""
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  LogSet on
  LogText "uninstall ${PRODUCT_NAME} ${PRODUCT_VERSION}"
  !insertmacro StopArgusForUpgrade
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ArgusAgent'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ArgusAgent'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ${SERVICE_NAME}'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ${SERVICE_NAME}'

  Delete "$SMPROGRAMS\Argus RM\Register this machine.lnk"
  Delete "$SMPROGRAMS\Argus RM\Argus Agent.lnk"
  RMDir "$SMPROGRAMS\Argus RM"
  DeleteRegKey HKLM "${UNINST_KEY}"
  LogSet off
  CopyFiles /SILENT "$INSTDIR\install.log" "$TEMP\Argus-uninstall.log"
  RMDir /r "$INSTDIR"
SectionEnd

Function .onInstSuccess
  Exec '"$INSTDIR\argus-tray.exe"'
FunctionEnd

; Rename in-use executables so new copies can be written beside them.
Function QuarantineInstalledExes
  Push $R0
  IfFileExists "$INSTDIR\argus-agent.exe" 0 +4
    Delete /REBOOTOK "$INSTDIR\argus-agent.exe.old"
    Rename "$INSTDIR\argus-agent.exe" "$INSTDIR\argus-agent.exe.old"
    LogText "renamed $INSTDIR\argus-agent.exe"
  IfFileExists "$INSTDIR\argus-tray.exe" 0 +4
    Delete /REBOOTOK "$INSTDIR\argus-tray.exe.old"
    Rename "$INSTDIR\argus-tray.exe" "$INSTDIR\argus-tray.exe.old"
    LogText "renamed $INSTDIR\argus-tray.exe"
  Pop $R0
FunctionEnd

Function WaitServiceGone
  Exch $R0
  Push $R1
  Push $0
  Push $1
  StrCpy $R1 0
  ${Do}
    nsExec::ExecToStack '"$SYSDIR\sc.exe" query $R0'
    Pop $0
    Pop $1
    ${If} $0 != "0"
      LogText "sc query $R0 exit $0"
      ${If} $1 != ""
        LogText "$1"
      ${EndIf}
      ${ExitDo}
    ${EndIf}
    IntOp $R1 $R1 + 1
    ${If} $R1 > 12
      LogText "sc query $R0 still exit $0"
      ${If} $1 != ""
        LogText "$1"
      ${EndIf}
      ${ExitDo}
    ${EndIf}
    Sleep 250
  ${Loop}
  Pop $1
  Pop $0
  Pop $R1
  Pop $R0
FunctionEnd
