local uv = vim.uv or vim.loop
local done = false
local code = 0

local input = assert(uv.new_pipe(false))
local output = assert(uv.new_pipe(false))
local server = assert(uv.new_pipe(false))
input:open(0)
output:open(1)

local function forward(from, to)
    from:read_start(function(err, data)
        if err or not data then
            done = true
        else
            to:write(data)
        end
    end)
end

server:connect(vim.g.gnvim_addr, function(err)
    if err then
        io.stderr:write("gnvim bridge: "..err.."\n")
        code = 1
        done = true
        return
    end
    forward(server, output)
    forward(input, server)
end)

while not done do
    vim.wait(1000, function() return done end, 10)
end
os.exit(code)
