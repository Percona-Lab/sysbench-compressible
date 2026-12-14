-- zipf_test.lua: distribution check for zipf.lua. sysbench zipf_test.lua --n=1000000 --exp=0.99 [--scramble] --events=1 --threads=1 run
sysbench.cmdline.options = { n = {"ids", 1000000}, exp = {"exponent", 0.99}, scramble = {"scrambled", false}, samples = {"samples", 1000000} }
function event()
   local z = require("zipf")
   local g = z.new(sysbench.opt.n, sysbench.opt.exp, sysbench.opt.scramble)
   local cnt, hist = {}, {}
   for _ = 1, sysbench.opt.samples do local id = z.next(g, sysbench.rand.uniform_double()); cnt[id] = (cnt[id] or 0) + 1 end
   local c = {} for _, v in pairs(cnt) do c[#c + 1] = v end
   table.sort(c, function(a, b) return a > b end)
   local tot, acc, out = sysbench.opt.samples, 0, {}
   for i, v in ipairs(c) do acc = acc + v
      for _, f in ipairs({0.001, 0.01, 0.1}) do if i == math.floor(sysbench.opt.n * f) then out[#out + 1] = string.format("top %.1f%% of ids: %.1f%% of accesses", f * 100, 100 * acc / tot) end end
   end
   local lo = 0 for id, v in pairs(cnt) do if id <= sysbench.opt.n * 0.01 then lo = lo + v end end
   print(table.concat(out, "; ") .. string.format("; distinct ids %d; accesses to the lowest 1%% of ids: %.1f%%", #c, 100 * lo / tot))
end
