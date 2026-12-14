# Assinatura Android: DEV e produção

## Identidade do aplicativo

- Produção: `applicationId=com.compreinotopo.app`.
- DEV: `applicationId=com.compreinotopo.app.dev`, aplicado automaticamente ao build Android `debug`.
- O sufixo DEV permite manter as duas instalações lado a lado no mesmo aparelho.
- Não altere o applicationId de produção depois da primeira distribuição pública.

## Política de chaves

Há duas identidades criptográficas independentes:

1. **DEV:** chave estável e dedicada a builds de desenvolvimento. Pode ser usada no computador Windows e no GitHub Actions para que APKs sucessivos atualizem a instalação DEV sem reinstalação. Não reutilizar em produção.
2. **Produção:** chave definitiva, mantida sob controle do mantenedor e gerada no Windows antes da primeira distribuição pública. Nunca gerar em runners efêmeros.

O repositório ignora `android/key.properties`, `android/dev-key.properties`, arquivos `.jks` e `.keystore`. Nunca faça commit desses arquivos, não os anexe a issues/PRs e não imprima senhas ou conteúdo Base64 em logs.

## Gerar a chave DEV no Windows

Pré-requisitos: JDK 17 instalado e `keytool` disponível no PATH. No PowerShell:

```powershell
keytool -help
$secureDir = Join-Path $env:USERPROFILE "secure"
New-Item -ItemType Directory -Force -Path $secureDir | Out-Null
icacls $secureDir /inheritance:r
icacls $secureDir /grant:r "$($env:USERNAME):(OI)(CI)F"
$devKeystore = Join-Path $secureDir "comprei-no-topo-dev.jks"
keytool -genkeypair -v -keystore "$devKeystore" -storetype JKS -keyalg RSA -keysize 3072 -validity 10000 -alias compreinotopo-dev
```

O `keytool` solicita as senhas interativamente. Não as coloque na linha de comando. Guarde o JKS e as senhas em locais protegidos; faça backup criptografado. A chave DEV não deve ser usada para assinar builds de produção.

Crie localmente `android/dev-key.properties` no clone do repositório:

```properties
storeFile=C:/Users/SEU_USUARIO/secure/comprei-no-topo-dev.jks
storePassword=SENHA_DO_KEYSTORE
keyAlias=compreinotopo-dev
keyPassword=SENHA_DA_CHAVE
```

O arquivo é ignorado pelo Git. Com ele, `flutter build apk --debug` gera o app DEV assinado com a chave estável. Sem ele, o Android usa a debug key local da máquina; essa instalação só é update-compatible enquanto a mesma debug key for reutilizada.

## GitHub Actions — APK DEV

O workflow gera um APK DEV separado, com applicationId `com.compreinotopo.app.dev`, e publica o artefato `android-dev` com retenção de 30 dias.

Para que os APKs DEV gerados pelo CI sejam atualizáveis entre execuções, configure manualmente os seguintes GitHub Actions repository secrets (ou secrets equivalentes em um Environment usado pelo workflow):

- `ANDROID_DEV_KEYSTORE_BASE64`: conteúdo Base64 do JKS DEV.
- `ANDROID_DEV_KEYSTORE_PASSWORD`: senha do keystore.
- `ANDROID_DEV_KEY_ALIAS`: alias `compreinotopo-dev`.
- `ANDROID_DEV_KEY_PASSWORD`: senha da chave.

O workflow falha se apenas parte dos quatro secrets estiver configurada. Se nenhum estiver configurado, o build DEV usa a debug key efêmera do runner: serve para validação e instalação inicial, mas APKs de execuções diferentes podem não atualizar a mesma instalação. Nenhum secret foi criado por esta mudança.

Para gerar o Base64 no Windows sem imprimir o conteúdo no terminal:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes($devKeystore)) | Set-Clipboard
```

Cole o conteúdo diretamente no secret do GitHub. Não o envie nesta conversa, em issues ou PRs.

## Chave permanente de produção

Pré-requisitos: JDK 17 instalado e `keytool` disponível no PATH. No PowerShell:

```powershell
$secureDir = Join-Path $env:USERPROFILE "secure"
New-Item -ItemType Directory -Force -Path $secureDir | Out-Null
icacls $secureDir /inheritance:r
icacls $secureDir /grant:r "$($env:USERNAME):(OI)(CI)F"
$keystore = Join-Path $secureDir "comprei-no-topo-release.jks"
keytool -genkeypair -v -keystore "$keystore" -storetype JKS -keyalg RSA -keysize 4096 -validity 10000 -alias compreinotopo
```

Faça backup criptografado do arquivo JKS em local independente. Guarde as senhas em um gerenciador de segredos. Perder a chave pode impedir atualizações compatíveis de APK distribuídos diretamente. A estratégia de assinatura da Google Play deve ser definida com cuidado antes do primeiro envio à loja.

Crie localmente `android/key.properties`:

```properties
storeFile=C:/Users/SEU_USUARIO/secure/comprei-no-topo-release.jks
storePassword=SENHA_DO_KEYSTORE
keyAlias=compreinotopo
keyPassword=SENHA_DA_CHAVE
```

## GitHub Actions — assinatura de produção

Quando houver autorização para preparar o pipeline de produção, configure secrets protegidos:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

A configuração desses secrets, GitHub Releases e publicação na Google Play continuam fora desta etapa e exigem autorização explícita. O pipeline de validação usa uma chave temporária descartável apenas para provar que APK e AAB podem ser assinados; esses artefatos são `android-ci-validation-only`, expiram em sete dias e não são releases de distribuição.

## Estado desta mudança

- Estratégia DEV com chave separada e applicationId distinto aprovada em 2026-12-14.
- Gradle e CI preparados para assinar DEV com chave estável quando os quatro secrets estiverem configurados.
- Geração da chave DEV e configuração manual dos secrets ainda pendentes; sem isso, o CI usa uma chave debug efêmera.
- A chave permanente de produção ainda não foi gerada e deverá ser definida antes da primeira distribuição pública.
- Nenhum secret foi cadastrado, nenhuma GitHub Release foi criada e nenhum AAB foi enviado à Google Play.
