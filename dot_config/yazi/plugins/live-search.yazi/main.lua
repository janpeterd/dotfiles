--- @since 26.8.15
--- @sync entry
-- Live multi-directory fd search using Yazi's built-in search view (`into_search`).
-- Picks directories from: current live-search session -> Space-selected dirs -> open tabs -> cwd.

local DEFAULT_INTERVAL = 2

local function fail(content)
	return ya.notify { title = "Live Search", content = tostring(content), timeout = 5, level = "error" }
end

local function strip_trailing_slash(p)
	if p == "/" then
		return "/"
	end
	return p:gsub("/+$", "")
end

local function normalize_dirs(dirs)
	local clean, seen = {}, {}
	for _, d in ipairs(dirs) do
		local p = strip_trailing_slash(d)
		if p ~= "" and not seen[p] then
			seen[p] = true
			clean[#clean + 1] = p
		end
	end
	table.sort(clean, function(a, b) return #a < #b end)

	local result = {}
	for _, d in ipairs(clean) do
		local nested = false
		for _, parent in ipairs(result) do
			if parent == "/" or d:sub(1, #parent + 1) == parent .. "/" then
				nested = true
				break
			end
		end
		if not nested then
			result[#result + 1] = d
		end
	end
	return result
end

local function common_root(dirs)
	if #dirs == 1 then
		return dirs[1]
	end
	local parts = {}
	for seg in dirs[1]:gmatch("[^/]+") do
		parts[#parts + 1] = seg
	end
	local prefix_len = #parts
	for i = 2, #dirs do
		local idx = 0
		for seg in dirs[i]:gmatch("[^/]+") do
			idx = idx + 1
			if idx > prefix_len or parts[idx] ~= seg then
				idx = idx - 1
				break
			end
		end
		if idx < prefix_len then
			prefix_len = idx
		end
	end
	if prefix_len == 0 then
		return "/"
	end
	return "/" .. table.concat(parts, "/", 1, prefix_len)
end

local get_context = ya.sync(function(state)
	local tab_id = cx.active.id.value
	local cur_cwd = tostring(cx.active.current.cwd)

	local existing = state.sessions and state.sessions[tab_id]
	local dirs = {}
	if existing and existing.cwd == cur_cwd then
		dirs = existing.dirs
	else
		for _, f in pairs(cx.active.selected) do
			if f.cha and f.cha.is_dir and f.url.spec.is_regular then
				dirs[#dirs + 1] = tostring(f.url)
			end
		end
		if #dirs == 0 then
			for i = 1, #cx.tabs do
				local u = cx.tabs[i].current.cwd
				if u.spec.is_regular then
					dirs[#dirs + 1] = tostring(u)
				end
			end
		end
	end

	return {
		tab_id = tab_id,
		dirs = dirs,
		last_query = state.last_query or "",
		show_hidden = cx.active.pref.show_hidden,
		interval = state.interval or DEFAULT_INTERVAL,
		fd_args = state.fd_args or {},
	}
end)

local function install_header(state)
	if state.header_hooked then
		return
	end
	state.header_hooked = true

	local orig_cwd = Header.cwd
	function Header:cwd()
		local s = state.sessions and state.sessions[self._tab.id.value]
		if not s or tostring(self._current.cwd) ~= s.cwd then
			return orig_cwd(self)
		end

		local max = self._area.w - self._right_width
		if max <= 0 then
			return ""
		end

		local head
		local meta = { "live: " .. (s.query ~= "" and s.query or "*") }
		if #s.dirs == 1 then
			head = ya.readable_path(s.root)
		elseif s.root == "/" then
			head = string.format("%d dirs", #s.dirs)
		else
			head = ya.readable_path(s.root)
			meta[#meta + 1] = string.format("%d dirs", #s.dirs)
		end

		if s.updated then
			meta[#meta + 1] = "updated " .. s.updated
		end
		if self._current.files.filter then
			meta[#meta + 1] = "filter: " .. tostring(self._current.files.filter)
		end
		if self._tab.finder then
			meta[#meta + 1] = "find: " .. tostring(self._tab.finder)
		end

		local text = string.format("%s (%s)", head, table.concat(meta, ", "))
		return ui.Span(ui.truncate(text, { max = max, rtl = true })):style(th.mgr.cwd)
	end
end

local start_session = ya.sync(function(state, tab_id, cwd_str, root_str, dirs, query)
	install_header(state)
	state.last_query = query
	state.seq = (state.seq or 0) + 1
	state.sessions = state.sessions or {}
	state.sessions[tab_id] = {
		token = state.seq,
		cwd = cwd_str,
		root = root_str,
		dirs = dirs,
		query = query,
		updated = nil,
	}
	return state.seq
end)

local touch_session = ya.sync(function(state, tab_id, token, updated)
	local s = state.sessions and state.sessions[tab_id]
	if s and s.token == token then
		s.updated = updated
		ui.render()
	end
end)

local is_session_active = ya.sync(function(state, tab_id, token, cwd_str)
	local s = state.sessions and state.sessions[tab_id]
	if not s or s.token ~= token then
		return false
	end
	for i = 1, #cx.tabs do
		local t = cx.tabs[i]
		if t.id.value == tab_id then
			if tostring(t.current.cwd) == cwd_str then
				return true, t.pref.show_hidden
			end
			state.sessions[tab_id] = nil
			return false
		end
	end
	state.sessions[tab_id] = nil
	return false
end)

local function scan(cwd, root_str, dirs, query, show_hidden, fd_args)
	local args = { "--color=never", "--absolute-path" }
	args[#args + 1] = show_hidden and "--hidden" or "--no-hidden"
	for _, a in ipairs(fd_args) do
		args[#args + 1] = a
	end
	args[#args + 1] = "--"
	args[#args + 1] = query
	for _, d in ipairs(dirs) do
		args[#args + 1] = d
	end

	local out, err = Command("fd"):arg(args):output()
	if not out then
		return nil, nil, Err("Failed to run `fd`: %s", err)
	elseif not out.status.success then
		return nil, nil, Err("`fd` failed (%s): %s", out.status.code, out.stderr)
	end

	local prefix = root_str == "/" and "/" or (root_str .. "/")
	local files, sigs, seen = {}, {}, {}

	for line in out.stdout:gmatch("[^\r\n]+") do
		local path = line:gsub("/+$", "")
		if path ~= "" and not seen[path] and path:sub(1, #prefix) == prefix then
			seen[path] = true
			local rel = path:sub(#prefix + 1)
			if rel ~= "" then
				local url = cwd:join(rel)
				local cha = fs.cha(url, true)
				if cha then
					files[#files + 1] = File { url = url, cha = cha }
					sigs[#sigs + 1] = string.format("%s\0%s\0%s", rel, tostring(cha.mtime), tostring(cha.len))
				end
			end
		end
	end

	table.sort(sigs)
	return files, table.concat(sigs, "\n"), nil
end

local function emit_files(cwd, files)
	local id = ya.id("ft")
	local dir = File { url = Url(cwd), cha = Cha { mode = tonumber("100644", 8) } }
	ya.emit("update_files", { op = fs.op("part", { id = id, url = Url(cwd), files = {} }) })
	if #files > 0 then
		ya.emit("update_files", { op = fs.op("part", { id = id, url = Url(cwd), files = files }) })
	end
	ya.emit("update_files", { op = fs.op("done", { id = id, file = dir }) })
end

local function setup(state, opts)
	opts = opts or {}
	if opts.interval then
		state.interval = opts.interval
	end
	if opts.fd_args then
		state.fd_args = opts.fd_args
	end
end

local function run(job)
	local ctx = get_context()
	local dirs = normalize_dirs(ctx.dirs)
	if #dirs == 0 then
		return fail("No local directories to search")
	end

	local query = job and job.args and job.args[1]
	if query == nil then
		local title = #dirs > 1 and string.format("Live search (%d dirs):", #dirs) or "Live search:"
		local value, event = ya.input {
			title = title,
			value = ctx.last_query,
			pos = { "top-center", y = 3, w = 50 },
		}
		if event ~= 1 then
			return
		end
		query = value
	end

	local root_str = common_root(dirs)
	local q_label = query ~= "" and query or "*"
	local label = "live " .. q_label

	local cwd = Url(root_str):into_search(label)
	local cwd_str = tostring(cwd)
	local token = start_session(ctx.tab_id, cwd_str, root_str, dirs, query)

	ya.emit("cd", { Url(cwd), source = "search" })

	local files, last_sig, err = scan(cwd, root_str, dirs, query, ctx.show_hidden, ctx.fd_args)
	if err then
		return fail(err)
	end
	emit_files(cwd, files)
	touch_session(ctx.tab_id, token, os.date("%H:%M:%S"))

	while true do
		ya.sleep(ctx.interval)
		local active, show_hidden = is_session_active(ctx.tab_id, token, cwd_str)
		if not active then
			return
		end

		local next_files, next_sig = scan(cwd, root_str, dirs, query, show_hidden, ctx.fd_args)
		if next_files then
			if not is_session_active(ctx.tab_id, token, cwd_str) then
				return
			end
			if next_sig ~= last_sig then
				emit_files(cwd, next_files)
				last_sig = next_sig
			end
			touch_session(ctx.tab_id, token, os.date("%H:%M:%S"))
		end
	end
end

local function entry(_, job)
	local preset = job and job.args and job.args[1]
	ya.async(function() run({ args = { preset } }) end)
end

return { setup = setup, entry = entry }
