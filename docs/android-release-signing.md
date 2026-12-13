# Assinatura Android de release

## Identidade do aplicativo

- `applicationId`: `com.compreinotopo.app`
- `namespace`: `com.compreinotopo.app`
- A classe `MainActivity` já utiliza o pacote Kotlin correspondente.
- Não altere o applicationId depois da primeira distribuição pública: ele identifica o aplicativo para Android e para a Google Play.

## Política de chaves

A chave de release permanente deve ser gerada em uma máquina sob controle do mantenedor e armazenada fora do repositório, preferencialmente em armazenamento criptografado e com backup seguro. Não gere a chave permanente em runners efêmeros do GitHub Actions.

O repositório ignora `android/key.properties`, arquivos `.jks` e `.keystore`. Nunca faça commit desses arquivos, não os anexe a issues/PRs e não imprima senhas ou conteúdo Base64 em logs.

## Gerar a chave permanente localmente

Em uma máquina confiável com JDK instalado, crie um diretório protegido fora do clone do repositório. Execute os comandos abaixo e informe as senhas nos prompts interativos do `keytool`:

```bash
mkdir -p "$HOME/secure"
chmod 700 "$HOME/secure"
```

```bash
keytool -genkeypair -v \
  -keystore "$HOME/secure/comprei-no-topo-release.jks" \
  -storetype JKS \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -alias compreinotopo
```

Proteja o arquivo e mantenha pelo menos um backup criptografado em local independente. Guarde as senhas em um gerenciador de segredos. Perder a chave pode impedir atualizações compatíveis de APK distribuídos diretamente; a estratégia de assinatura da Google Play deve ser definida com cuidado antes do primeiro envio à loja.

Crie localmente `android/key.properties` (arquivo já ignorado pelo Git):

```properties
storeFile=/caminho/absoluto/seguro/comprei-no-topo-release.jks
storePassword=SENHA_DO_KEYSTORE
keyAlias=compreinotopo
keyPassword=SENHA_DA_CHAVE
```

Substitua os valores de exemplo localmente. Não compartilhe esse arquivo.

## GitHub Actions — configuração futura

Quando houver autorização para preparar o pipeline com a chave permanente, configure secrets no ambiente protegido de release:

- `ANDROID_KEYSTORE_BASE64`: conteúdo Base64 do arquivo JKS.
- `ANDROID_KEYSTORE_PASSWORD`: senha do keystore.
- `ANDROID_KEY_ALIAS`: alias da chave.
- `ANDROID_KEY_PASSWORD`: senha da chave.

O workflow de release deverá decodificar o JKS em `$RUNNER_TEMP`, configurar `ANDROID_KEYSTORE_PATH` e as demais variáveis, executar Gradle com `REQUIRE_ANDROID_RELEASE_SIGNING=true`, e apagar o material temporário em um passo `if: always()`. Restringir o ambiente protegido a revisores/autorizadores apropriados. Nunca imprimir os valores dos secrets.

## CI atual

O workflow de validação gera uma chave temporária e descartável no runner para provar que APK e AAB podem ser assinados. Os artefatos são nomeados `android-ci-validation-only`, expiram em sete dias e **não são releases de distribuição**. Essa chave não é reutilizada e não deve ser confundida com a chave permanente do aplicativo.

O Gradle mantém fallback para a chave debug em builds locais sem configuração de release, mas o pipeline pode ativar `REQUIRE_ANDROID_RELEASE_SIGNING=true`; nesse modo, a compilação falha se a configuração de assinatura estiver ausente.

## Estado desta mudança

- Nenhuma chave permanente foi gerada por esta automação.
- Nenhum secret foi cadastrado no GitHub.
- Nenhuma GitHub Release foi criada ou publicada.
- Nenhum AAB foi enviado à Google Play.
