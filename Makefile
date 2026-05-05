prep-mobile:
	flutter clean
	flutter pub get

ios-sim:
	./scripts/build_ios_simulator.sh

android-debug:
	./scripts/build_android_debug.sh

android-release:
	./scripts/build_android_release.sh

android-aab:
	./scripts/build_android_appbundle.sh
