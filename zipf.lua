-- zipf.lua: Zipfian row ids for sysbench 1.0.x (which has no zipfian distribution; sysbench 1.1 has one).
-- Generator from Gray et al., "Quickly generating billion-record synthetic databases" (as in YCSB's
-- ZipfianGenerator); exponent theta in (0, 1). Rank 1 is the hottest.
-- Scrambled (YCSB ScrambledZipfian): the rank is hashed (FNV-1a 64) onto the id range, so hot rows are spread over the
-- whole table instead of sitting together at the lowest ids (and on a few pages).
local M = {}
local ffi = require("ffi")

local function zeta(n, theta)
   local s = 0
   for i = 1, n do s = s + 1 / (i ^ theta) end
   return s
end

function M.new(n, theta, scrambled)
   assert(theta > 0 and theta < 1, "zipf exponent must be in (0, 1)")
   local g = { n = n, theta = theta, scrambled = scrambled }
   g.zetan = zeta(n, theta)
   g.zeta2 = 1 + 0.5 ^ theta
   g.alpha = 1 / (1 - theta)
   g.eta = (1 - (2 / n) ^ (1 - theta)) / (1 - g.zeta2 / g.zetan)
   return g
end

local FNV_OFFSET = 0xcbf29ce484222325ULL
local FNV_PRIME = 0x100000001b3ULL
local function fnv1a64(x)
   local h = FNV_OFFSET
   local v = ffi.cast("uint64_t", x)
   for _ = 1, 8 do
      h = bit.bxor(h, bit.band(v, 0xff))
      h = h * FNV_PRIME
      v = bit.rshift(v, 8)
   end
   return h
end

-- next rank in [1, n] (1 = most popular); with scrambling, an id in [1, n]
function M.next(g, u)
   local uz = u * g.zetan
   local r
   if uz < 1 then
      r = 1
   elseif uz < g.zeta2 then
      r = 2
   else
      r = 1 + math.floor(g.n * (g.eta * u - g.eta + 1) ^ g.alpha)
      if r > g.n then r = g.n end
   end
   if g.scrambled then
      return tonumber(fnv1a64(r) % ffi.cast("uint64_t", g.n)) + 1
   end
   return r
end

return M
