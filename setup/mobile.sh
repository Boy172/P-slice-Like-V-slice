#!/bin/bash
echo Making the haxelib and setuping folder in same time...
echo Installing dependencies...

# Universal
haxelib git flixel https://github.com/FunkinCrew/flixel.git 85273538e0c9e9273d7830c232d62e78be8d7439 --quiet --skip-dependencies
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666 --quiet --skip-dependencies
haxelib install tink_core 1.26.0
haxelib git flxanimate https://github.com/Psych-Slice/FlxAnimate.git 82a720663f9ed6328d91a727c2b17501d91e3b11 --quiet --skip-dependencies
haxelib git flixel-animate https://github.com/FunkinCrew/flixel-animate.git f3f211c82187c17d19492cc4ad1c287cbd05840e --quiet --skip-dependencies
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis b6717304eb154f7b1201ca56b789c01b6a43439f --quiet --skip-dependencies
haxelib git hxcpp https://github.com/FunkinCrew/hxcpp.git 16b6ad69cde1eb9d16eac29a319bc0ccb4dce925 --quiet --skip-dependencies

haxelib git openfl https://github.com/FunkinCrew/openfl.git a9c473b10bc18af9d0101d9837aa96b8bfacc047 --quiet --skip-dependencies
haxelib dev lime "$(pwd)/lime"

haxelib git flixel-addons https://github.com/FunkinCrew/flixel-addons.git 922bcc04bb8eac7dd69fc208877d94c8dc239dd2 --quiet --skip-dependencies
haxelib install flixel-tools 1.5.1 --quiet --skip-dependencies
haxelib install hscript-iris 1.1.3 --quiet
haxelib install tjson 1.4.0 --quiet

# Specific
haxelib git hxdiscord_rpc https://github.com/MAJigsaw77/hxdiscord_rpc f9353b9edce10f4605d125dd1bda24ac36898bfb --quiet --skip-dependencies
haxelib install hxvlc 2.3.5 --quiet --skip-dependencies
haxelib git extension-haptics https://github.com/LimeExtensions/extension-haptics.git 8978b34b437f943a0d164bd6b3d8b69bd0025081 --quiet --skip-dependencies
haxelib install extension-androidtools 2.2.2 --quiet --skip-dependencies
haxelib git linc_luajit https://github.com/Psych-Slice/linc_luajit-mobile.git --quiet
haxelib git away3d https://github.com/openfl/away3d.git 13f5b2f4f1e2b4e95ac910a4021f902d8afa83ce --quiet --skip-dependencies

(cd "$(haxelib libpath hxcpp)/tools/hxcpp" && haxe compile.hxml) || exit 1
python3 setup/patch-flxanimate.py "$(haxelib libpath flxanimate)" || exit 1
python3 setup/patch-openfl.py "$(haxelib libpath openfl)" || exit 1
python3 setup/patch-flixel.py "$(haxelib libpath flixel)" || exit 1
python3 setup/patch-hxvlc.py "$(haxelib libpath hxvlc)" || exit 1
python3 setup/patch-away3d.py "$(haxelib libpath away3d)" || exit 1

echo Finished!
