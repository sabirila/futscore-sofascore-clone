# Assinatura do APK

O Android só atualiza um app por cima do outro se os dois tiverem a mesma chave. Crie a chave uma vez e use-a sempre.

> **Guarde o arquivo da chave e a senha em dois lugares seguros.** Se perder um deles, quem já instalou o app terá de desinstalar para receber novas versões. Nunca envie a chave ao repositório nem a compartilhe em conversas.

## 1. Criar a chave

É preciso um computador com Java (JDK 17 ou mais recente). Execute fora da pasta do projeto:

```
keytool -genkeypair -v -keystore xandao-release.p12 -storetype PKCS12 -alias xandao -keyalg RSA -keysize 4096 -validity 10000
```

O comando pede uma senha e alguns dados. O nome informado fica visível no certificado do APK.

## 2. Converter para texto

O texto gerado equivale à chave: apague o arquivo `.txt` depois do passo 3.

Windows (PowerShell):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\xandao-release.p12")) | Set-Content chave.txt
```

macOS ou Linux:

```bash
base64 < xandao-release.p12 | tr -d '\n' > chave.txt
```

## 3. Cadastrar no GitHub

No repositório, abra **Settings > Secrets and variables > Actions > New repository secret** e crie:

| Nome | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | conteúdo de `chave.txt` |
| `ANDROID_KEYSTORE_PASSWORD` | senha da chave |
| `ANDROID_KEY_ALIAS` | `xandao` |

## 4. Gerar o APK

Em **Actions > Build Android APK > Run workflow**, execute na `main`. O passo "Verify APK signature" mostra o certificado usado.

Na primeira instalação com a chave nova, desinstale a versão antiga. Depois disso, as próximas instalam por cima.

## Compilar no próprio computador (opcional)

Crie `android/key.properties`, que o Git já ignora:

```properties
storeFile=/caminho/completo/xandao-release.p12
storePassword=SUA_SENHA
keyAlias=xandao
```

No Windows, use barras normais no caminho (`C:/chaves/xandao-release.p12`).

O CI usa o número da execução como `versionCode`. Para instalar uma compilação local por cima de uma do CI, passe um número maior: `flutter build apk --release --build-number 999`. Depois disso, o CI só atualiza esse aparelho quando ultrapassar esse número.
