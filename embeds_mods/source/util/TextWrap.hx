package util;

import flixel.text.FlxText;

/**
 * 中日文断行工具。
 *
 * 英文/西语靠引擎按空格换行，断点天然落在词边界；中日文没有空格，引擎只能按字硬切，
 * 于是会出现“标点被挤到下一行”“末行只剩一个字”这种情况。
 * 这里按 FlxText 当前字体的真实宽度手动断行：优先断在标点之后，标点不放到行首，
 * 末行太短时回到前一处标点重新分配。
 */
class TextWrap
{
	static inline var BREAK_AFTER:String = "，。、；：！？…）」』】》〉/／ ";
	static inline var NO_LINE_START:String = "，。、；：！？…）」』】》〉";
	static inline var MIN_TAIL:Int = 4;

	/**
	 * @param text      原始文本
	 * @param field     用于测量宽度的文本框（同一字体、同一字号）
	 * @param maxWidth  可用宽度
	 * @return          已插入换行的文本
	 */
	public static function wrap(text:String, field:FlxText, maxWidth:Float):String
	{
		if (text == null || text.length == 0 || field == null || maxWidth <= 0)
			return text;

		var out:Array<String> = [];
		for (rawLine in text.split("\n"))
		{
			var parts:Array<String> = pieces(rawLine, field, maxWidth);
			parts = balance(parts, field, maxWidth);
			for (p in parts)
				out.push(p);
		}
		return out.join("\n");
	}

	/**
	 * 逐字累加，优先在最后一个标点处断行。
	 */
	static function pieces(line:String, field:FlxText, maxWidth:Float):Array<String>
	{
		var parts:Array<String> = [];
		var rest:String = line;

		while (measure(field, rest) > maxWidth && rest.length > 1)
		{
			var cur:String = "";
			var cut:Int = 0;

			for (i in 0...rest.length)
			{
				var ch:String = rest.charAt(i);
				if (measure(field, cur + ch) <= maxWidth)
				{
					cur += ch;
					if (BREAK_AFTER.indexOf(ch) >= 0)
						cut = cur.length;
				}
				else
					break;
			}

			if (cur.length == 0)
			{
				cur = rest.charAt(0);
				cut = 1;
			}
			if (cut == 0)
				cut = cur.length;

			// 下一行开头是标点时，尽量把这个标点留在上一行
			var next:String = (cut < rest.length) ? rest.charAt(cut) : "";
			if (next != "" && NO_LINE_START.indexOf(next) >= 0 && measure(field, rest.substr(0, cut) + next) <= maxWidth)
				cut++;

			parts.push(rest.substr(0, cut));
			rest = rest.substr(cut);
		}

		parts.push(rest);
		return parts;
	}

	/**
	 * 末行只剩一两个字时，把它和前一行合并，再在中间的标点处重新断开。
	 */
	static function balance(parts:Array<String>, field:FlxText, maxWidth:Float):Array<String>
	{
		if (parts.length < 2)
			return parts;

		var last:String = parts[parts.length - 1];
		if (last.length > MIN_TAIL)
			return parts;

		var headIndex:Int = parts.length - 2;
		var merged:String = parts[headIndex] + last;
		var mergedW:Float = measure(field, merged);

		if (mergedW <= maxWidth)
		{
			parts.splice(headIndex, 2);
			parts.insert(headIndex, merged);
			return parts;
		}

		var bestPos:Int = -1;
		var bestScore:Float = 0;
		var mid:Float = mergedW * 0.5;

		for (i in 0...merged.length - 1)
		{
			var ch:String = merged.charAt(i);
			if (BREAK_AFTER.indexOf(ch) < 0)
				continue;

			var head:String = merged.substr(0, i + 1);
			var tail:String = merged.substr(i + 1);
			if (tail.length == 0)
				continue;
			if (measure(field, head) > maxWidth || measure(field, tail) > maxWidth)
				continue;

			var score:Float = Math.abs(measure(field, head) - mid);
			if (bestPos < 0 || score < bestScore)
			{
				bestPos = i + 1;
				bestScore = score;
			}
		}

		if (bestPos > 0)
		{
			parts.splice(headIndex, 2);
			parts.insert(headIndex, merged.substr(0, bestPos));
			parts.insert(headIndex + 1, merged.substr(bestPos));
		}

		return parts;
	}

	/**
	 * 用文本框自己的字体测量，避免另一套字体/回退字体带来的偏差。
	 */
	static function measure(field:FlxText, s:String):Float
	{
		var tf = field.textField;
		if (tf == null)
			return 0;

		var oldText:String = tf.text;
		var oldWrap:Bool = tf.wordWrap;

		tf.wordWrap = false;
		tf.text = s;
		var w:Float = tf.textWidth;

		tf.text = oldText;
		tf.wordWrap = oldWrap;
		return w;
	}
}
