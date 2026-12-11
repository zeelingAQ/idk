package hscript;

class Config {
	// Runs support for custom classes in these
	public static final ALLOWED_CUSTOM_CLASSES = [
		#if !DOCUMENTATION
		"flixel",

		"funkin",
		#if MODCHARTING_FEATURES
		"modchart.engine",
		"modchart.backend.standalone",
		#end
		#end
	];

	// Runs support for abstract support in these
	public static final ALLOWED_ABSTRACT_AND_ENUM = [
		#if !DOCUMENTATION
		"flixel",
		"openfl",

		"haxe.xml",
		"haxe.CallStack",
		"funkin",
		#end
	];

	// Incase any of your files fail
	// These are the module names
	public static final DISALLOW_CUSTOM_CLASSES = [

	];

	public static final DISALLOW_ABSTRACT_AND_ENUM = [
		"funkin.backend.scripting.events.sprite.PlayAnimContext", // Error: expected member name or ';' after declaration specifiers, Due to define macro from math.h
	];

	@:unreflective
	public static final IMPORT_BLACKLIST:Array<String> = [
		
	];

	// 新版 hscript-improved(codename-dev) 的 VariableCache 需要这两个接口，补上否则编译报 no field isBlocked
	public static function isBlocked(className:String):Bool {
		if (className == null) return false;
		for (blocked in IMPORT_BLACKLIST)
			if (className == blocked || StringTools.startsWith(className, blocked + "."))
				return true;

		return false;
	}
}
