; Instalador da Can para Windows, feito com o Inno Setup 6.7 ou mais novo.
;
; Depois do build de release, compile na raiz do projeto:
;   flutter build windows --release
;   iscc installer\can-setup.iss
;
; O instalador sai em build\installer\Can-Setup-<versão>.exe.

#define AppName "Can"
#define AppExeName "can_desktop.exe"
#define ReleaseDir AddBackslash(SourcePath) + "..\build\windows\x64\runner\Release"
#define AppExePath ReleaseDir + "\" + AppExeName

#if !FileExists(AppExePath)
  #error Rode "flutter build windows --release" antes de compilar o instalador.
#endif

; A versão vem do executável, que o Flutter gera a partir do pubspec.yaml.
#define VersionMajor 0
#define VersionMinor 0
#define VersionRevision 0
#define VersionBuild 0
#expr GetVersionComponents(AppExePath, VersionMajor, VersionMinor, VersionRevision, VersionBuild)
#define AppVersion Str(VersionMajor) + "." + Str(VersionMinor) + "." + Str(VersionRevision)

[Setup]
; O AppId identifica a Can no Windows: não pode mudar entre versões, senão uma
; atualização vira uma segunda instalação.
AppId={{7DB3FAD5-BC2C-4E7A-93B5-F6BF2F186866}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Can
AppCopyright=Copyright (C) 2026 Can. Projeto acadêmico.
VersionInfoVersion={#AppVersion}
VersionInfoDescription=Instalador da Can
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExeName}

; Sem administrador, a Can vai para a pasta de programas do usuário; com
; administrador, para "Arquivos de Programas", para todos os usuários. Os jogos
; baixados pela biblioteca ficam sempre em %LOCALAPPDATA%\Can\Jogos.
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

; O Flutter só gera o app para Windows 10 ou mais novo, em 64 bits.
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

OutputDir=..\build\installer
OutputBaseFilename=Can-Setup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2/max
SolidCompression=yes

; Identidade visual: a Can só tem a paleta escura (fundo #0F172A).
WizardStyle=modern dark
WizardBackColor=#0F172A
WizardImageFile=images\wizard-100.png,images\wizard-125.png,images\wizard-150.png,images\wizard-200.png,images\wizard-250.png
WizardSmallImageFile=images\wizard-small-100.png,images\wizard-small-125.png,images\wizard-small-150.png,images\wizard-small-200.png,images\wizard-small-250.png

; A página de boas-vindas vem desligada no Inno Setup 6; é nela que aparece a
; imagem grande com a marca.
DisableWelcomePage=no

; Fecha a Can aberta antes de atualizar os arquivos, sem reiniciar o Windows.
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

; A tradução padrão trata o programa no masculino ("o Can") e usa "pra". A
; marca é feminina ("a Can"), então as mensagens que a pessoa vê são reescritas.
[Messages]
WelcomeLabel1=Boas-vindas ao instalador da [name]
WelcomeLabel2=Isto vai instalar a [name/ver] no seu computador.%n%nNa Can você compra, guarda e joga os seus jogos.%n%nÉ recomendável fechar os outros programas antes de continuar.
ClickNext=Clique em Avançar para continuar ou em Cancelar para sair do instalador.
PrivilegesRequiredOverrideTitle=Modo de instalação
PrivilegesRequiredOverrideInstruction=Para quem instalar a Can?
PrivilegesRequiredOverrideText1=A %1 pode ser instalada para todos os usuários deste computador (exige administrador) ou só para você.
PrivilegesRequiredOverrideText2=A %1 pode ser instalada só para você ou para todos os usuários deste computador (exige administrador).
PrivilegesRequiredOverrideAllUsers=Instalar para &todos os usuários
PrivilegesRequiredOverrideAllUsersRecommended=Instalar para &todos os usuários (recomendado)
PrivilegesRequiredOverrideCurrentUser=Instalar só para &mim
PrivilegesRequiredOverrideCurrentUserRecommended=Instalar só para &mim (recomendado)
SetupAppRunningError=A %1 está aberta.%n%nFeche a Can e clique em OK para continuar, ou em Cancelar para sair.
UninstallAppRunningError=A %1 está aberta.%n%nFeche a Can e clique em OK para continuar, ou em Cancelar para sair.
ExitSetupMessage=A instalação não terminou. Se você sair agora, a Can não será instalada.%n%nVocê pode abrir o instalador de novo depois para terminar.%n%nSair do instalador?
SelectDirDesc=Onde a [name] deve ser instalada?
SelectDirLabel3=A [name] será instalada na pasta abaixo.
SelectDirBrowseLabel=Para continuar, clique em Avançar. Para escolher outra pasta, clique em Procurar.
SelectTasksLabel2=Escolha as tarefas adicionais para a instalação da [name] e clique em Avançar.
ReadyLabel1=Tudo pronto para instalar a [name] no seu computador.
ReadyLabel2a=Clique em Instalar para continuar, ou em Voltar para revisar ou mudar alguma escolha.
ReadyLabel2b=Clique em Instalar para continuar.
PreparingDesc=Preparando a instalação da [name] no seu computador.
InstallingLabel=Aguarde enquanto a [name] é instalada no seu computador.
FinishedHeadingLabel=A [name] está instalada
FinishedLabelNoIcons=A [name] foi instalada no seu computador.
FinishedLabel=A [name] foi instalada no seu computador. Você pode abri-la pelos atalhos criados.
ClickFinish=Clique em Concluir para sair do instalador.
ShutdownBlockReasonInstallingApp=Instalando a %1.
ConfirmUninstall=Tem certeza de que quer remover a %1 do seu computador?
UninstallStatusLabel=Aguarde enquanto a %1 é removida do seu computador.
UninstalledAll=A %1 foi removida do seu computador.
UninstalledMost=A %1 foi desinstalada.%n%nAlguns itens não puderam ser removidos e podem ser apagados à mão.
StatusUninstalling=Desinstalando a %1...
ShutdownBlockReasonUninstallingApp=Desinstalando a %1.

[CustomMessages]
RemoveGamesQuestion=Apagar também os jogos instalados pela Can?%n%nEles estão em %1.%n%nSe você escolher "Não", eles continuam no computador e voltam a aparecer como instalados se você instalar a Can de novo.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; A pasta Release inteira: o executável sozinho não abre sem as DLLs e a pasta
; data. As DLLs do Visual C++ já vêm nela (windows/CMakeLists.txt).
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[Code]
// Os jogos da biblioteca ficam fora da pasta do programa, então o desinstalador
// pergunta antes de apagá-los. "Não" é o padrão, e é a resposta numa
// desinstalação silenciosa: ninguém perde um jogo sem ter escolhido isso.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  GamesDir: String;
begin
  if CurUninstallStep <> usPostUninstall then
    Exit;
  GamesDir := ExpandConstant('{localappdata}\Can\Jogos');
  if not DirExists(GamesDir) then
    Exit;
  if SuppressibleMsgBox(FmtMessage(CustomMessage('RemoveGamesQuestion'), [GamesDir]),
    mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
    DelTree(GamesDir, True, True, True);
end;
