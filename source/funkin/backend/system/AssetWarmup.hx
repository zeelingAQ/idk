package funkin.backend.system;

import flixel.FlxG;
import funkin.backend.assets.Paths;
import funkin.game.PlayState;

/**
 * 进打歌前的“预热”：把这一首会用到的图集提前解出来，塞进 Paths 的帧表里。
 * 每次只做一张，由转场界面按帧调用，避免一帧解一堆图把帧数顶掉。
 * 只用主线程，不碰线程池——解码/上传都不会跨线程出问题。
 */
class AssetWarmup
{
	public var keys:Array<String> = [];

	var index:Int = 0;

	public function new(keys:Array<String>)
	{
		this.keys = keys;
	}

	// 用普通方法而不是属性：hscript 里 Reflect.field 取不到 getter 属性
	public function getTotal():Int
		return keys.length;

	public function getProgress():Float
	{
		if (keys.length == 0) return 1;
		return index / keys.length;
	}

	public function isDone():Bool
		return index >= keys.length;

	/** 解一处图集（含 sparrow / 多图 / animate 判断），结果留在 Paths.tempFramesCache */
	public function step():Void
	{
		if (isDone()) return;
		final key:String = keys[index++];
		try
		{
			final frames = Paths.getFrames(key);
			if (frames != null && frames.parent != null)
				Paths.pinGraphic(frames.parent);
		}
		catch (e:Dynamic)
		{
			// 缺图/坏图直接跳过，不影响进歌
		}
	}

	inline static function push(list:Array<String>, key:String):Void
	{
		if (key == null || key == '' || list.contains(key)) return;
		if (Paths.framesExists(key)) list.push(key);
	}

	/** 收集当前曲目会用到的图集：箭头 + HUD + 每个 strumLine 的角色 */
	public static function forSong():Array<String>
	{
		// 上一首钉住的贴图这时候解锁，切状态时自然回收，不越玩越占
		Paths.unpinWarmed();

		final out:Array<String> = [];

		push(out, 'game/healthBar');
		push(out, 'game/notes/default');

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
						push(out, 'characters/$cn');
					}
				}
			}
		}

		return out;
	}
}
