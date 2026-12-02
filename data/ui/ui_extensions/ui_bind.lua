#include "ui_defs.lua"

Ui.bind = function()
    local bindObj = {
        _isBind = true,
        _isUiObject = false,

        bindChain = {},
        opChain = {},

        __index = function (table, key)
            local b = deepcopy(table)
            b.bindChain[#b.bindChain + 1] = key
            return b
        end,

        getValue = function(self, obj)
            -- find correct value
            local value = obj
            for key in iter(self.bindChain) do
                if value[key] == nil then
                    return nil
                end

                if type(value[key]) == 'function' then
                    value = value[key](value)
                else
                    value = value[key]
                end
            end

            local operandValue = function(operand)
                local rv = nil
                if Ui.isBind(operand) then
                    rv = operand:getValue(obj)
                else
                    rv = operand
                end

                return rv
            end

            -- apply operations on the value
            for oper in iter(self.opChain) do
                if oper.op == "not" then
                    value = not value
                elseif oper.op == "and" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value and rv
                elseif oper.op == "or" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value or rv
                elseif oper.op == "eq" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value == rv
                elseif oper.op == "mul" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value * rv
                elseif oper.op == "divr" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value / rv
                elseif oper.op == "divl" then
                    local lv = operandValue(oper.operand)
                    if lv == nil then
                        return nil
                    end
                    value = lv / value
                elseif oper.op == "addr" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value + rv
                elseif oper.op == "addl" then
                    local lv = operandValue(oper.operand)
                    if lv == nil then
                        return nil
                    end
                    value = lv + value
                elseif oper.op == "subr" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = value - rv
                elseif oper.op == "subl" then
                    local lv = operandValue(oper.operand)
                    if lv == nil then
                        return nil
                    end
                    value = lv - value
                elseif oper.op == "concatr" then
                    local rv = operandValue(oper.operand)
                    if rv == nil then
                        return nil
                    end
                    value = tostring(value) .. tostring(rv)
                elseif oper.op == "concatl" then
                    local lv = operandValue(oper.operand)
                    if lv == nil then
                        return nil
                    end
                    value = tostring(lv) .. tostring(value)
                elseif oper.op == "call" then
                    value = oper.operand(obj, value)
                elseif oper.op == "fcall" then
                    if oper.fargs.n == 0 then
                        value = oper.operand()
                    else
                        local fargs = tableTransform(oper.fargs, operandValue)
                        value = oper.operand(unpack(fargs, 1, oper.fargs.n))
                    end
                elseif oper.op == "str" then
                    value = tostring(value)
                elseif oper.op == "apply" then
                    value = oper.operand(value)
                end
            end

            return value
        end,

        resolve = function(self, srcObj, dstObj, dstKey)
            local value = self:getValue(srcObj)

            if value ~= nil then
                dstObj[dstKey] = value
            end
        end,

        bnot = function(self)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "not", operand = copy }
            return copy
        end,

        band = function(self, other)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "and", operand = other }
            return copy
        end,

        bor = function(self, other)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "or", operand = other }
            return copy
        end,

        __eq = function(a, b)
            local copy
            local operand
            if Ui.isBind(a) then
                copy = deepcopy(a)
                operand = b
            else
                copy = deepcopy(b)
                operand = a
            end

            copy.opChain[#copy.opChain + 1] = { op = "eq", operand = operand }
            return copy
        end,

        __mul = function(a,b)
            local copy
            local operand
            if Ui.isBind(a) then
                copy = deepcopy(a)
                operand = b
            else
                copy = deepcopy(b)
                operand = a
            end

            copy.opChain[#copy.opChain + 1] = { op = "mul", operand = operand }
            return copy
        end,

        __div = function(a,b)
            local copy
            if Ui.isBind(a) then
                copy = deepcopy(a)
                copy.opChain[#copy.opChain + 1] = { op = "divr", operand = b }
            else
                copy = deepcopy(b)
                copy.opChain[#copy.opChain + 1] = { op = "divl", operand = a }
            end

            return copy
        end,

        __add= function(a,b)
            local copy
            if Ui.isBind(a) then
                copy = deepcopy(a)
                copy.opChain[#copy.opChain + 1] = { op = "addr", operand = b }
            else
                copy = deepcopy(b)
                copy.opChain[#copy.opChain + 1] = { op = "addl", operand = a }
            end

            return copy
        end,

        __sub = function(a,b)
            local copy
            if Ui.isBind(a) then
                copy = deepcopy(a)
                copy.opChain[#copy.opChain + 1] = { op = "subr", operand = b }
            else
                copy = deepcopy(b)
                copy.opChain[#copy.opChain + 1] = { op = "subl", operand = a }
            end

            return copy
        end,

        __concat = function(a, b)
            local copy
            if Ui.isBind(a) then
                copy = deepcopy(a)
                copy.opChain[#copy.opChain + 1] = { op = "concatr", operand = b }
            else
                copy = deepcopy(b)
                copy.opChain[#copy.opChain + 1] = { op = "concatl", operand = a }
            end

            return copy
        end,

        call = function(self, f)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "call", operand = f }
            return copy
        end,

        fcall = function(self, f, ...)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "fcall", operand = f, fargs = tablePack(...) }
            return copy
        end,

        apply = function(self, f)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "apply", operand = f }
            return copy
        end,

        str = function(self)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "str", operand = copy }
            return copy
        end,

        equals = function(self, value)
            local copy = deepcopy(self)
            copy.opChain[#copy.opChain + 1] = { op = "eq", operand = value }
            return copy
        end
    }

    setmetatable(bindObj, bindObj)
    return bindObj
end

Ui.isBind = function(obj)
    return (type(obj) == "table") and (obj._isBind == true)
end