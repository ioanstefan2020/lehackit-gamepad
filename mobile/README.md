# lehackit mobile flutter client

flutter app that sends udp input state to server

## run with usb
1. enable developer mode and usb debugging on phone
2. accept authorize prompt
3. run
```bash
docker compose run --rm flutter-env flutter run
```

## build apk
```bash
docker compose run --rm flutter-env flutter build apk
```
apk path: `build/app/outputs/flutter-apk/app-release.apk`
