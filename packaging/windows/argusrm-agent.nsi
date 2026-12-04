!include "MUI2.nsh"
!include "LogicLib.nsh"

!define PRODUCT_NAME "Argus RM Agent"
!define PRODUCT_PUBLISHER "roojs"
!define SERVICE_NAME "argus-agent"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ArgusAgent"
!define SERVICE_POLL_LIMIT 30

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

!include "StrFunc.nsh"
${StrLoc}
${StrTrimNewLines}

Var RollbackArmed
Var BackupDir
Var AsideDir
Var BackupVersion
Var BackupOk
Var RestoreOk
Var ServiceUp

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

; Stop the service and kill tray and agent so the install tree can be copied.
!macro StopArgusForUpgrade
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ${SERVICE_NAME}'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ArgusAgent'
  ExecWait 'taskkill /F /IM argus-tray.exe' $0
  LogText "taskkill /F /IM argus-tray.exe exit $0"
  ExecWait 'taskkill /F /IM argus-agent.exe' $0
  LogText "taskkill /F /IM argus-agent.exe exit $0"
  Sleep 500
!macroend

; The agent starts this exe inside the service job. Stopping the
; service kills that job. A scheduled task is outside the job, so
; the copy can stop the service and start it again. A launch that
; is already that task, or is not silent, installs here.
Function RelaunchOutsideService
  ${StrLoc} $0 $CMDLINE "/RELAUNCHED" ">"
  ${If} $0 != ""
    Return
  ${EndIf}
  ${StrLoc} $0 $CMDLINE " /S" ">"
  ${If} $0 == ""
    Return
  ${EndIf}
  Delete "$TEMP\argus-upgrade-done.txt"
  FileOpen $9 "$TEMP\argus-upgrade.cmd" w
  FileWrite $9 '@echo off$\r$\n'
  FileWrite $9 '"$EXEPATH" /S /RELAUNCHED$\r$\n'
  FileClose $9
  nsExec::ExecToStack 'schtasks /Create /F /TN ArgusAgentUpgrade /SC ONCE /ST 23:59 /RU SYSTEM /RL HIGHEST /TR "cmd /c $TEMP\argus-upgrade.cmd"'
  Pop $0
  Pop $1
  ${If} $0 != 0
    Return
  ${EndIf}
  nsExec::ExecToStack 'schtasks /Run /TN ArgusAgentUpgrade'
  Pop $0
  Pop $1
  ${If} $0 != 0
    Return
  ${EndIf}
  StrCpy $3 0
  relaunch_wait:
    IfFileExists "$TEMP\argus-upgrade-done.txt" relaunch_read
    IntCmp $3 300 relaunch_giveup
    Sleep 1000
    IntOp $3 $3 + 1
    Goto relaunch_wait
  relaunch_giveup:
    Abort
  relaunch_read:
    FileOpen $9 "$TEMP\argus-upgrade-done.txt" r
    FileRead $9 $R8
    FileClose $9
    nsExec::ExecToStack 'schtasks /Delete /F /TN ArgusAgentUpgrade'
    Pop $0
    Pop $1
    Delete "$TEMP\argus-upgrade.cmd"
    ${StrLoc} $0 $R8 "failed" ">"
    ${If} $0 != ""
      Abort
    ${EndIf}
    Quit
FunctionEnd

Function WriteUpgradeMarker
  Pop $R8
  FileOpen $9 "$TEMP\argus-upgrade-done.txt" w
  FileWrite $9 "$R8$\r$\n"
  FileClose $9
FunctionEnd

Function .onInit
  StrCpy $RollbackArmed "0"
  Call RelaunchOutsideService
  CreateDirectory "$INSTDIR"
  LogSet on
  LogText "${PRODUCT_NAME} ${PRODUCT_VERSION}"
FunctionEnd

Section "Argus RM Agent" SecMain
  SectionIn RO

  Call ArmRollback

  !insertmacro StopArgusForUpgrade
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ArgusAgent'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ${SERVICE_NAME}'
  Push "ArgusAgent"
  Call WaitServiceGone
  Push "${SERVICE_NAME}"
  Call WaitServiceGone

  Call QuarantineInstalledExes

  DetailPrint "Installing files into $INSTDIR"
  LogText "installing files into $INSTDIR"
  SetOutPath "$INSTDIR"
  File /r "${INST_SRC}\*.*"

  Delete /REBOOTOK "$INSTDIR\argus-agent.exe.old"
  Delete /REBOOTOK "$INSTDIR\argus-tray.exe.old"

  !insertmacro RunLogged '"$SYSDIR\sc.exe" create ${SERVICE_NAME} binPath= "$INSTDIR\argus-agent.exe" start= auto DisplayName= "Argus RM Agent"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" description ${SERVICE_NAME} "Argus Remote Manager agent for a managed machine"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" start ${SERVICE_NAME}'

  Call WaitServiceRunning
  ${If} $ServiceUp != "1"
    LogText "service did not reach RUNNING"
    Abort
  ${EndIf}
  LogText "service is RUNNING"
  ; A later failure must not swap out a service that already stayed up.
  StrCpy $RollbackArmed "0"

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

  IfFileExists "$BackupDir\argus-agent.exe" 0 backup_kept
    RMDir /r "$BackupDir"
    RMDir /r "$AsideDir"
    Delete "$INSTDIR\rollback-version.txt"
    LogText "backup removed"
  backup_kept:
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
  RMDir /r "$INSTDIR.pre-upgrade-backup"
  RMDir /r "$INSTDIR.pre-upgrade-aside"
  RMDir /r "$INSTDIR"
SectionEnd

Function .onInstSuccess
  Push "ok"
  Call WriteUpgradeMarker
  Exec '"$INSTDIR\argus-tray.exe"'
FunctionEnd

Function .onInstFailed
  Push "failed"
  Call WriteUpgradeMarker
  ${If} $RollbackArmed != "1"
    LogText "install failed, no rollback"
    Return
  ${EndIf}
  StrCpy $RollbackArmed "0"
  StrCpy $BackupDir "$INSTDIR.pre-upgrade-backup"
  StrCpy $AsideDir "$INSTDIR.pre-upgrade-aside"
  IfFileExists "$BackupDir\argus-agent.exe" 0 rollback_no_witness
  IfFileExists "$BackupDir\rollback-version.txt" 0 rollback_no_witness
  DetailPrint "Restoring the previous Argus install"
  LogText "restoring $INSTDIR from $BackupDir"
  !insertmacro StopArgusForUpgrade
  Call SwapBackupIntoPlace
  ${If} $RestoreOk != "1"
    LogText "rollback swap failed"
    !insertmacro RunLogged '"$SYSDIR\sc.exe" start ${SERVICE_NAME}'
    Return
  ${EndIf}
  !insertmacro RunLogged '"$SYSDIR\sc.exe" stop ${SERVICE_NAME}'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" delete ${SERVICE_NAME}'
  Push "${SERVICE_NAME}"
  Call WaitServiceGone
  !insertmacro RunLogged '"$SYSDIR\sc.exe" create ${SERVICE_NAME} binPath= "$INSTDIR\argus-agent.exe" start= auto DisplayName= "Argus RM Agent"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" description ${SERVICE_NAME} "Argus Remote Manager agent for a managed machine"'
  !insertmacro RunLogged '"$SYSDIR\sc.exe" start ${SERVICE_NAME}'
  Call WaitServiceRunning
  ${If} $ServiceUp == "1"
    RMDir /r "$AsideDir"
    LogText "rollback service is RUNNING"
    Return
  ${EndIf}
  LogText "rollback service did not reach RUNNING"
  Return
  rollback_no_witness:
  LogText "rollback backup has no witness"
FunctionEnd

; Copy a running install aside, or keep a backup whose version marker
; matches the registered version. A mismatch with no installed exe aborts
; and leaves that backup on disk.
Function ArmRollback
  StrCpy $RollbackArmed "0"
  StrCpy $BackupDir "$INSTDIR.pre-upgrade-backup"
  StrCpy $AsideDir "$INSTDIR.pre-upgrade-aside"

  IfFileExists "$BackupDir\argus-agent.exe" 0 arm_no_backup
  IfFileExists "$BackupDir\rollback-version.txt" 0 arm_no_backup
  Call ReadRollbackMarker
  ReadRegStr $3 HKLM "${UNINST_KEY}" "DisplayVersion"
  ${If} $3 == ""
    StrCpy $3 "unknown"
  ${EndIf}
  LogText "backup version $BackupVersion registry $3"
  ${If} $BackupVersion == $3
    LogText "keeping backup $BackupDir"
    IfFileExists "$INSTDIR\argus-agent.exe" arm_use_backup 0
    Call SwapBackupIntoPlace
    ${If} $RestoreOk != "1"
      Abort
    ${EndIf}
    Call MakeRollbackBackup
    ${If} $BackupOk != "1"
      Abort
    ${EndIf}
    arm_use_backup:
    StrCpy $RollbackArmed "1"
    Return
  ${EndIf}
  IfFileExists "$INSTDIR\argus-agent.exe" 0 arm_mismatch_no_exe
  LogText "replacing stale backup"
  RMDir /r "$BackupDir"
  Goto arm_no_backup
  arm_mismatch_no_exe:
  LogText "backup version does not match and no agent exe is installed"
  Abort

  arm_no_backup:
  IfFileExists "$INSTDIR\argus-agent.exe" 0 arm_fresh
  Call MakeRollbackBackup
  ${If} $BackupOk != "1"
    Abort
  ${EndIf}
  StrCpy $RollbackArmed "1"
  Return
  arm_fresh:
  LogText "fresh install"
FunctionEnd

Function MakeRollbackBackup
  StrCpy $BackupOk "0"
  !insertmacro StopArgusForUpgrade
  CreateDirectory "$BackupDir"
  ; A trailing backslash makes xcopy treat the destination as a directory.
  ; Two backslashes survive CommandLineToArgvW quote parsing.
  StrCpy $R1 "$BackupDir\\"
  DetailPrint "Backing up $INSTDIR"
  LogText "copy $INSTDIR to $BackupDir"
  nsExec::ExecToStack '"$SYSDIR\xcopy.exe" /E /I /Y /Q /H "$INSTDIR" "$R1"'
  Pop $0
  Pop $1
  ${If} $1 != ""
    DetailPrint "$1"
    LogText "$1"
  ${EndIf}
  LogText "xcopy exit $0"
  ${If} $0 != "0"
    Goto backup_copy_failed
  ${EndIf}
  IfFileExists "$BackupDir\argus-agent.exe" 0 backup_copy_failed
  IfFileExists "$INSTDIR\gio\modules\libgiognutls.dll" 0 backup_marker
  IfFileExists "$BackupDir\gio\modules\libgiognutls.dll" 0 backup_copy_failed
  backup_marker:
  Call WriteRollbackMarker
  IfFileExists "$BackupDir\rollback-version.txt" 0 backup_copy_failed
  StrCpy $BackupOk "1"
  LogText "backup ready $BackupDir"
  Return
  backup_copy_failed:
  LogText "backup failed"
  RMDir /r "$BackupDir"
  !insertmacro RunLogged '"$SYSDIR\sc.exe" start ${SERVICE_NAME}'
FunctionEnd

Function WriteRollbackMarker
  ReadRegStr $3 HKLM "${UNINST_KEY}" "DisplayVersion"
  ${If} $3 == ""
    StrCpy $3 "unknown"
  ${EndIf}
  StrCpy $BackupVersion $3
  ClearErrors
  FileOpen $R0 "$BackupDir\rollback-version.txt" w
  IfErrors marker_write_failed
  FileWrite $R0 "$3$\r$\n"
  FileClose $R0
  LogText "rollback marker $3"
  Return
  marker_write_failed:
  LogText "rollback marker write failed"
FunctionEnd

Function ReadRollbackMarker
  StrCpy $BackupVersion ""
  ClearErrors
  FileOpen $R0 "$BackupDir\rollback-version.txt" r
  IfErrors marker_read_done
  FileRead $R0 $BackupVersion
  FileClose $R0
  ${StrTrimNewLines} $BackupVersion $BackupVersion
  marker_read_done:
FunctionEnd

; Move the failed tree aside and the backup into $INSTDIR. The log file
; is closed first so the directory rename can succeed.
Function SwapBackupIntoPlace
  StrCpy $RestoreOk "0"
  LogSet off
  Sleep 300
  SetOutPath "$TEMP"
  ClearErrors
  CopyFiles /SILENT "$INSTDIR\install.log" "$TEMP\Argus-install-failed.log"
  IfFileExists "$AsideDir" 0 swap_aside_clear
    RMDir /r "$AsideDir"
  swap_aside_clear:
  IfFileExists "$INSTDIR" 0 swap_move_backup
    ClearErrors
    Rename "$INSTDIR" "$AsideDir"
    IfErrors swap_failed
  swap_move_backup:
  ClearErrors
  Rename "$BackupDir" "$INSTDIR"
  IfErrors swap_undo
  IfFileExists "$INSTDIR\argus-agent.exe" 0 swap_undo
  StrCpy $RestoreOk "1"
  LogSet on
  LogText "restored $INSTDIR"
  LogText "failure log $TEMP\Argus-install-failed.log"
  Return
  swap_undo:
  Rename "$AsideDir" "$INSTDIR"
  swap_failed:
  LogSet on
  LogText "restore did not complete"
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

Function WaitServiceRunning
  Push $R1
  Push $0
  Push $1
  Push $2
  StrCpy $ServiceUp "0"
  StrCpy $R1 0
  DetailPrint "Waiting for ${SERVICE_NAME}"
  ${Do}
    nsExec::ExecToStack '"$SYSDIR\sc.exe" query ${SERVICE_NAME}'
    Pop $0
    Pop $1
    LogText "sc query ${SERVICE_NAME} attempt $R1 exit $0"
    ${If} $1 != ""
      LogText "$1"
    ${EndIf}
    ${If} $1 != ""
      ${StrLoc} $2 $1 "RUNNING" ">"
      ${If} $2 != ""
        StrCpy $ServiceUp "1"
        ${ExitDo}
      ${EndIf}
    ${EndIf}
    IntOp $R1 $R1 + 1
    ${If} $R1 >= ${SERVICE_POLL_LIMIT}
      ${ExitDo}
    ${EndIf}
    Sleep 500
  ${Loop}
  Pop $2
  Pop $1
  Pop $0
  Pop $R1
FunctionEnd
