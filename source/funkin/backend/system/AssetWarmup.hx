package funkin.backend.system;

import flixel.FlxG;
import funkin.backend.assets.Paths;
import funkin.game.PlayState;

/**
 * 进打歌前的“预热”：把这一首会用到的贴图提前解码进 FlxG.bitmap。
 * 每次只做一张，由转场界面按帧调用，避免一帧解一堆图把帧数顶掉。
 * 只用主线程，不碰线程池——解码/上传都不会跨线程出问题。
 */
class AssetWarmup
{
	public var paths:Array<String> = [];

	var index:Int = 0;

	public function new(paths:Array<String>)
	{
		this.paths = paths;
	}

	public var total(get, null):Int;

	inline function get_total():Int
		return paths.length;

	public var progress(get, null):Float;

	function get_progress():Float
	{
		if (paths.length == 0) return 1;
		return index / paths.length;
	}

	public var done(get, null):Bool;

	inline function get_done():Bool
		return index >= paths.length;

	/** 解一张，解码结果直接进 FlxG.bitmap，后面 loadGraphic 会命中 */
	public function step():Void
	{
		if (done) return;
		final p:String = paths[index++];
		try
		{
			FlxG.bitmap.add(p);
		}
		catch (e:Dynamic)
		{
			// 缺图/坏图直接跳过，不影响进歌
		}
	}

	inline static function push(list:Array<String>, p:String):Void
	{
		if (p == null || list.contains(p)) return;
		if (openfl.utils.Assets.exists(p)) list.push(p);
	}

	/** 收集当前曲目会用到的图：HUD 通用件 + 每个 strumLine 的角色图集 */
	public static function forSong():Array<String>
	{
		final out:Array<String> = [];

		for (k in ['game/healthBar', 'game/healthBarBG'])
			push(out, Paths.image(k));

		final song = PlayState.SONG;
		if (song != null)
		{
			final lines:Array<Dynamic> = cast Reflect.field(song, 'strumLines');
			if (lines != null)
			{
				for (strumLine in lines)
				{
					if (strumLine == null) continue;
					final chars:Array<String> = cast Reflect.field(strumLine, 'characters');
					if (chars == null) continue;
					for (cn in chars)
					{
						if (cn == null || cn == '') continue;
						push(out, Paths.getPath('images/characters/$cn.png'));
						push(out, Paths.getPath('images/characters/$cn/spritemap.png'));
						push(out, Paths.getPath('images/characters/$cn/1.png'));
					}
				}
			}
		}

		return out;
	}
}
