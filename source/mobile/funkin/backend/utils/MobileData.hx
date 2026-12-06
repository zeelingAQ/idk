package mobile.funkin.backend.utils;

#if TOUCH_CONTROLS
import haxe.ds.Map;
import haxe.Json;
import haxe.io.Path;
import openfl.utils.Assets;
import flixel.util.FlxSave;
import flixel.math.FlxMath;

/**
 * ...
 * @author: Karim Akra
 */
class MobileData
{
	public static var actionModes:Map<String, TouchButtonsData> = new Map();
	public static var dpadModes:Map<String, TouchButtonsData> = new Map();

	public static var save:FlxSave;

	public static function init()
	{
		save = new FlxSave();
		save.bind('MobileControls', #if sys 'YoshiCrafter29/CodenameEngine' #else 'CodenameEngine' #end);

		setDefaultMap('assets/mobile/DPadModes', dpadModes);
		setDefaultMap('assets/mobile/ActionModes', actionModes);
		#if MOD_SUPPORT
		final moddyFolder:String = (ModsFolder.currentModFolder != null
			&& ModsFolder.currentModFolder != "default") ? '${ModsFolder.modsPath}${ModsFolder.currentModFolder}/mobile' : '';
		if (FileSystem.exists(moddyFolder) && FileSystem.isDirectory(moddyFolder))
		{
			setModMap('$moddyFolder/DPadModes', dpadModes);
			setModMap('$moddyFolder/ActionModes', actionModes);
		}
		#end
	}

	/** 打歌十字键的公共尺寸：按键边长、四个方向离中心的距离 */
	public static var CROSS_SIZE:Int = 170;
	public static var CROSS_DIST:Int = 140;

	/** 打歌十字键：中心点（没自定义过就按左右模式给默认位置） */
	public static function crossCenterX():Float
	{
		if (Options.crossPadX >= 0)
			return Options.crossPadX;
		return 150;
	}

	public static function crossCenterY():Float
	{
		if (Options.crossPadY >= 0)
			return Options.crossPadY;
		return FlxG.height - 150;
	}

	/** 某个键的默认中心点：直接照搬界面那套 LEFT_FULL 的摆位（左下 2×2 菱形），闪避键放右下角跟 B 键同位 */
	public static function defaultCrossKeyCenter(dir:String):Array<Float>
	{
		// UI 按键的 JSON 坐标是左上角，这里换算成中心点
		final w:Float = 132 * 1.5;
		final h:Float = 125 * 1.5;
		return switch (dir)
		{
			case 'UP': [147 + w / 2, 607.5 + h / 2];
			case 'LEFT': [0 + w / 2, 750 + h / 2];
			case 'RIGHT': [294 + w / 2, 750 + h / 2];
			case 'DOWN': [147 + w / 2, 894 + h / 2];
			default: [1548 + w / 2, 894 + h / 2];
		};
	}

	/** 某个键实际用的中心点（拖过就用拖的） */
	/** 存档版本：以前的“点空白吸键”会把键吸到手指底下，老坐标一律作废 */
	static var CROSS_SAVE_VER:Int = 3;
	static var _verChecked:Bool = false;

	static function checkCrossKeysVersion():Void
	{
		if (_verChecked)
			return;
		_verChecked = true;
		if (save == null)
			return;
		final v = Reflect.field(save.data, 'crossKeysVersion');
		if (v == null || v < CROSS_SAVE_VER)
		{
			save.data.crossKeys = {};
			Options.crossPadX = -1;
			Options.crossPadY = -1;
			Reflect.setField(save.data, 'crossKeysVersion', CROSS_SAVE_VER);
			save.flush();
		}
	}

	public static function crossKeyCenter(dir:String):Array<Float>
	{
		checkCrossKeysVersion();
		if (save != null && save.data.crossKeys != null)
		{
			final v = Reflect.field(save.data.crossKeys, dir);
			if (v != null)
				return [clampX(v[0], dir), clampY(v[1], dir)];
		}
		final d = defaultCrossKeyCenter(dir);
		return [clampX(d[0], dir), clampY(d[1], dir)];
	}

	/** 键心的安全范围：保证整个按键都在屏幕内，免得存到屏幕外就再也拖不回来 */
	public static function keyRadius(dir:String):Float
		return (dir == 'EXTRA_1' ? CROSS_SIZE * 0.9 : CROSS_SIZE) * 0.62;

	public static function clampX(x:Float, dir:String):Float
	{
		final r = keyRadius(dir);
		return FlxMath.bound(x, r, FlxG.width - r);
	}

	public static function clampY(y:Float, dir:String):Float
	{
		final r = keyRadius(dir);
		return FlxMath.bound(y, r, FlxG.height - r);
	}

	public static function setCrossKeyCenter(dir:String, x:Float, y:Float):Void
	{
		if (save == null)
			return;
		if (save.data.crossKeys == null)
			save.data.crossKeys = {};
		Reflect.setField(save.data.crossKeys, dir, [x, y]);
	}

	public static function clearCrossKeys():Void
	{
		if (save == null)
			return;
		save.data.crossKeys = {};
		save.flush();
	}

	public static function hasCrossKeys():Bool
		return save != null && save.data.crossKeys != null && Reflect.fields(save.data.crossKeys).length > 0;

	static function padKey(touchPad:TouchPad):String
		return '${touchPad.curDPadMode}|${touchPad.curActionMode}';

	/** 把在编辑器里拖好的位置存下来（按布局+按键组区分） */
	public static function savePadPositions(touchPad:TouchPad):Void
	{
		if (save.data.padPos == null)
			save.data.padPos = {};

		var list:Array<Dynamic> = [];
		for (button in touchPad)
		{
			if (!Std.isOfType(button, TouchButton))
				continue;
			list.push({x: button.x, y: button.y});
		}
		Reflect.setField(save.data.padPos, padKey(touchPad), list);
		save.flush();
	}

	/** 把存下来的位置套回新创建出来的 TouchPad */
	public static function applyPadPositions(touchPad:TouchPad):Void
	{
		if (save.data.padPos == null)
			return;

		var list:Dynamic = Reflect.field(save.data.padPos, padKey(touchPad));
		if (list == null)
			return;

		var index:Int = 0;
		for (button in touchPad)
		{
			if (!Std.isOfType(button, TouchButton))
				continue;
			var item:Dynamic = Reflect.field(list, Std.string(index));
			if (item != null)
			{
				button.x = item.x;
				button.y = item.y;
			}
			index++;
		}
	}

	public static function hasCustomPadPositions(touchPad:TouchPad):Bool
		return save.data.padPos != null && Reflect.field(save.data.padPos, padKey(touchPad)) != null;

	public static function resetPadPositions(touchPad:TouchPad):Void
	{
		if (save.data.padPos == null)
			return;
		Reflect.deleteField(save.data.padPos, padKey(touchPad));
		save.flush();
	}

	public static function clearTouchPadData()
	{
		dpadModes.clear();
		actionModes.clear();
	}

	private static function setDefaultMap(folder:String, map:Map<String, TouchButtonsData>)
	{
		for (file in readDirectory(folder))
		{
			if (Path.extension(file) == 'json')
			{
				file = Path.join([folder, Path.withoutDirectory(file)]);
				var str = Assets.getText(file);
				var json:TouchButtonsData = cast Json.parse(str);
				var mapKey:String = Path.withoutDirectory(Path.withoutExtension(file));
				map.set(mapKey, json);
			}
		}
	}

	private static function readDirectory(path:String):Array<String>
	{
		var filteredList:Array<String> = Assets.list().filter(f -> f.startsWith(path));
		var results:Array<String> = [];
		for (i in filteredList.copy())
		{
			var slashsCount:Int = path.split('/').length;
			if (path.endsWith('/'))
				slashsCount -= 1;

			if (i.split('/').length - 1 != slashsCount)
			{
				filteredList.remove(i);
			}
		}
		for (item in filteredList)
		{
			@:privateAccess
			for (library in lime.utils.Assets.libraries.keys())
			{
				var libPath:String = '$library:$item';
				if (library != 'default' && Assets.exists(libPath) && !results.contains(libPath))
					results.push(libPath);
				else if (Assets.exists(item) && !results.contains(item))
					results.push(item);
			}
		}
		return results.map(f -> f.substr(f.lastIndexOf("/") + 1));
	}

	#if MOD_SUPPORT
	private static function setModMap(folder:String, map:Map<String, TouchButtonsData>)
	{
		for (file in FileSystem.readDirectory(folder))
		{
			if (Path.extension(file) == 'json')
			{
				file = Path.join([folder, Path.withoutDirectory(file)]);
				var str = File.getContent(file);
				var json:TouchButtonsData = cast Json.parse(str);
				var mapKey:String = Path.withoutDirectory(Path.withoutExtension(file));
				map.set(mapKey, json);
			}
		}
	}
	#end
}

typedef TouchButtonsData =
{
	buttons:Array<ButtonsData>
}

typedef ButtonsData =
{
	button:String, // what TouchButton should be used, must be a valid TouchButton var from TouchPad as a string.
	graphic:String, // the graphic of the button, usually can be located in the TouchPad xml .
	x:Float, // the button's X position on screen.
	y:Float, // the button's Y position on screen.
	color:String // the button color, default color is white.
}
#end
