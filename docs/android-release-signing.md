# Assinatura Android de release

## Identidade do aplicativo

- `applicationId`: `com.compreinotopo.app`
- `namespace`: `com.compreinotopo.app`
- A classe `MainActivity` já utiliza o pacote Kotlin correspondente.
- Não altere o applicationId depois da primeira distribuição pública: ele identifica o aplicativo para Android e para a Google Play.

## Política de chaves

A chave de release permanente será gerada no Windows do mantenedor, em ambiente sob seu controle, e armazenada fora do repositório. Mantenha o arquivo em diretório protegido, uma cópia de backup criptografada em local independente e as senhas em um gerenciador de segredos. Não gere a chave permanente em runners efêmeros do GitHub Actions.

O repositório ignora `android/key.properties`, arquivos `.jks` e `.keystore`. Nunca faça commit desses arquivos, não os anexe a issues/PRs e não imprima senhas ou conteúdo Base64 em logs.

## Gerar a chave permanente no Windows

Pré-requisitos: JDK 17 instalado e `keytool` disponível no PATH. No PowerShell, confirme:

```powershell
keytool -help
```

Crie um diretório fora do clone do repositório e restrinja as permissões ao seu usuário:

```powershell
$secureDir = Join-Path $env:USERPROFILE "secure"
New-Item -ItemType Directory -Force -Path $secureDir | Out-Null
icacls $secureDir /inheritance:r
icacls $secureDir /grant:r "$($env:USERNAME):(OI)(CI)F"
$keystore = Join-Path $secureDir "comprei-no-topo-release.jks"
```

Gere o keystore. O `keytool` solicitará as senhas interativamente; não as coloque na linha de comando:

```powershell
keytool -genkeypair -v -keystore "$keystore" -storetype JKS -keyalg RSA -keysize 4096 -validity 10000 -alias compreinotopo
```

Confira se a chave foi criada e se o alias está correto. O comando solicitará a senha do keystore:

```powershell
keytool -list -v -keystore "$keystore" -alias compreinotopo
```

Faça backup criptografado do arquivo JKS em local independente. Guarde as senhas em um gerenciador de segredos. Perder a chave pode impedir atualizações compatíveis de APK distribuídos diretamente; a estratégia de assinatura da Google Play deve ser definida com cuidado antes do primeiro envio à loja.

Crie localmente `android/key.properties` no clone do repositório (o arquivo já é ignorado pelo Git). Use barras normais no caminho Windows para evitar problemas de escape no arquivo Properties:

```properties
storeFile=C:/Users/SEU_USUARIO/secure/comprei-no-topo-release.jks
storePassword=SENHA_DO_KEYSTORE
keyAlias=compreinotopo
keyPassword=SENHA_DA_CHAVE
```

Substitua os valores de exemplo localmente. Não compartilhe esse arquivo, as senhas nem o keystore. Não cole esses valores nesta conversa.

## GitHub Actions — configuração futura

Quando houver autorização para preparar o pipeline com a chave permanente, configure secrets no ambiente protegido de release:

- `ANDROID_KEYSTORE_BASE64`: conteúdo Base64 do arquivo JKS.
- `ANDROID_KEYSTORE_PASSWORD`: senha do keystore.
- `ANDROID_KEY_ALIAS`: alias da chave.
- `ANDROID_KEY_PASSWORD`: senha da chave.

O workflow de release deverá decodificar o JKS em `$RUNNER_TEMP`, configurar `ANDROID_KEYSTORE_PATH` e as demais variáveis, executar Gradle com `REQUIRE_ANDROID_RELEASE_SIGNING=true`, e apagar o material temporário em um passo `if: always()`. Restringir o ambiente protegido a revisores/autorizadores apropriados. Nunca imprimir os valores dos secrets. A configuração dos secrets depende de autorização explícita e não faz parte desta etapa.

## CI e builds locais

O workflow de validação gera uma chave temporária e descartável no runner para provar que APK e AAB podem ser assinados. Os artefatos são nomeados `android-ci-validation-only`, expiram por sete dias e **não são releases de distribuição**. Essa chave não é reutilizada e não deve ser confundida com a chave permanente do aplicativo.

Todos os builds Gradle do tipo `release` exigem configuração de keystore (`android/key.properties` ou variáveis `ANDROID_KEYSTORE_*`). Não existe fallback para a chave debug. Builds locais de desenvolvimento continuam disponíveis pelo tipo `debug`; builds release sem keystore falham intencionalmente.

O Gradle aceita `android/key.properties` ou variáveis de ambiente. A assinatura de release é obrigatória por padrão, inclusive em builds locais; a chave debug nunca é usada como fallback para release.

## Estado desta mudança

- Geração da chave permanente no Windows aprovada pelo mantenedor, mas ainda não executada.
- A chave permanente não será substituída depois de uma distribuição pública direta de APK sem avaliar a perda de compatibilidade de atualização; a decisão de chave final deve ocorrer antes da primeira GitHub Release.
- Nenhuma chave permanente foi gerada por esta automação.
- Nenhum secret foi cadastrado no GitHub.
- Nenhuma GitHub Release foi criada ou publicada.
- Nenhum AAB foi enviado à Google Play.
