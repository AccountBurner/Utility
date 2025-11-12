-- will also perform basic runtime validation on script arguments

local assert = assert
local type = type
local setfenv = setfenv

LPH_ENCNUM = function(toEncrypt, ...)
    assert(type(toEncrypt) == "number" and #{...} == 0, "LPH_ENCNUM only accepts a single constant double or integer as an argument.")
    return toEncrypt
end
LPH_NUMENC = LPH_ENCNUM

LPH_ENCSTR = function(toEncrypt, ...)
    assert(type(toEncrypt) == "string" and #{...} == 0, "LPH_ENCSTR only accepts a single constant string as an argument.")
    return toEncrypt
end
LPH_STRENC = LPH_ENCSTR

LPH_ENCFUNC = function(toEncrypt, encKey, decKey, ...)
    -- not checking decKey value since this shim is meant to be used without obfuscation/whitelisting
    assert(type(toEncrypt) == "function" and type(encKey) == "string" and #{...} == 0, "LPH_ENCFUNC accepts a constant function, constant string, and string variable as arguments.")
    return toEncrypt
end
LPH_FUNCENC = LPH_ENCFUNC

LPH_JIT = function(f, ...)
    assert(type(f) == "function" and #{...} == 0, "LPH_JIT only accepts a single constant function as an argument.")
    return f
end
LPH_JIT_MAX = LPH_JIT

LPH_NO_VIRTUALIZE = function(f, ...)
    assert(type(f) == "function" and #{...} == 0, "LPH_NO_VIRTUALIZE only accepts a single constant function as an argument.")
    return f
end

LPH_NO_UPVALUES = function(f, ...)
    assert(type(setfenv) == "function", "LPH_NO_UPVALUES can only be used on Lua versions with getfenv & setfenv")
    assert(type(f) == "function" and #{...} == 0, "LPH_NO_UPVALUES only accepts a single constant function as an argument.")
    return f
end

LPH_CRASH = function(...)
    assert(#{...} == 0, "LPH_CRASH does not accept any arguments.")
end

local hookManager = {};
hookManager.entries = {};

function hookManager:hook(label, func, replacement)
    local entry = {};
    
    if not islclosure(func) then
        entry.func = func;
        entry.old = hookfunction(func, replacement);
    else
        local funcEnv = getfenv(func);
        local env = setmetatable({hook = replacement}, {
            __index = funcEnv,
            __newindex = funcEnv,
        });
        
        entry.func = func;
        entry.old = hookfunction(func, setfenv(LPH_NO_VIRTUALIZE(function(...)
            return hook(...);
        end), env));
    end;
    
    self.entries[label] = entry;
    return entry.old;
end;

function hookManager:dispose()
    for label, entry in pairs(self.entries) do
        hookfunction(entry.func, entry.old);
    end;
    table.clear(self.entries);
end;

return hookManager;
