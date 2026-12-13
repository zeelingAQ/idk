package openfl.utils;

#if web
import js.html.XMLHttpRequest;

/**
 * [web port] Synchronous plain-text loader used as a fallback when lime's
 * asset manifest cannot serve a TEXT asset synchronously (always the case on
 * HTML5 unless the asset was explicitly preloaded).
 *
 * Results are cached per resolved URL, so repeated reads are free.
 */
class WebText
{
	static var cache:Map<String, String> = new Map();
	static var missing:Map<String, Bool> = new Map();

	public static function get(path:String):String
	{
		if (path == null || path == "") return null;

		var clean = path.split("?")[0];
		var candidates:Array<String> = [clean];
		if (!StringTools.startsWith(clean, "assets/")) candidates.push("assets/" + clean);
		if (StringTools.startsWith(clean, "assets/")) candidates.push(clean.substr(7));

		for (c in candidates)
		{
			if (cache.exists(c)) return cache.get(c);
			if (missing.exists(c)) continue;

			var data = fetch(c);
			if (data == null)
			{
				missing.set(c, true);
				continue;
			}
			cache.set(c, data);
			return data;
		}
		return null;
	}

	static function fetch(url:String):String
	{
		try
		{
			var req = new XMLHttpRequest();
			req.open("GET", url, false);
			req.overrideMimeType("text/plain");
			req.send();
			if (req.status == 200 && req.responseText != null) return req.responseText;
			// status 0 happens for file:// or opaque responses; accept non-empty text
			if (req.status == 0 && req.responseText != null && req.responseText != "") return req.responseText;
		}
		catch (e:Dynamic) {}
		return null;
	}
}
#end