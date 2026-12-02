
function isTable(obj)
    return type(obj) == 'table'
end


function isArray(table)
  if not isTable(table) then
    return false
  end

  -- objects always return empty size
  if #table > 0 then
    return true
  end

  -- only object can have empty length with elements inside
  for k, v in pairs(table) do
    return false
  end

  -- if no elements it can be array and not at same time
  return true
end


function iter(collection)
    local index = 0
    local count = #collection

    return function ()
        index = index + 1

        if index <= count then
            return collection[index], index
        end
       
        return nil
   end 
end


function filter(collection, predicate)
    local index = 0
    local count = #collection
     
    return function ()
        index = index + 1
        
        while index <= count and (not predicate(collection[index], index)) do
            index = index + 1
        end

        if index <= count and predicate(collection[index], index) then
            return collection[index], index
        end
       
        return nil
   end 
end


function tableFieldsToArray(t)
    local fields = {}
    for k, v in pairs(t) do
        fields[#fields + 1] = { key = k, value = v }
    end

    return fields
end


function tableCombine(t1, t2)
    for i=1,#t2 do
        t1[#t1 + 1] = t2[i]
    end
    
    return t1
end


function tableCombinedCopy(t1, t2)
    local t = {}
    tableCombine(t, t1)
    tableCombine(t, t2)
    return t
end


function tableContains(t, predicate)
    local isFound = false
    local foundItem = nil

    if type(predicate) == 'function' then
        for i, v in pairs(t) do
            if predicate(v, i) then 
                isFound = true
                foundItem = v
                break
            end
        end
    else
        for i, v in pairs(t) do
            if v == predicate then 
                isFound = true
                foundItem = v
                break
            end
        end
    end

    return isFound, foundItem
end


function tableFilter(t, predicate)
    local out = {}

    for i, v in ipairs(t) do
        if predicate(v, i) then
            table.insert(out, v)
        end
    end

    return out
end


function tableKeyValueFilter(t, predicate)
    local out = {}
    for k, v in pairs(t) do
        if predicate(k, v) then
            out[k] = v
        end
    end

    return out
end


function tableCount(t, predicate)
    local counter = 0

    for i, v in ipairs(t) do
        if predicate(v, i) then
            counter = counter + 1
        end
    end

    return counter
end


function tableTransform(t, transfromFunction)
    local out = {}

    for i, v in ipairs(t) do
        table.insert(out, transfromFunction(v, i))
    end

    return out
end


function tableAccumulate(t, fn, init)
    local acc = init
    for k, v in ipairs(t) do
        if 1 == k and not init then
            acc = v
        else
            acc = fn(acc, v)
        end
    end
    return acc
end


function tableFirst(t, predicate)
    for i, v in ipairs(t) do
        if predicate(v, i) then
            return v, i
        end
    end

    return nil, 0
end


function tableKeyValueFirst(t, predicate)
    for k, v in pairs(t) do
        if predicate(k, v) then
            return k, v
        end
    end

    return nil, nil
end


function tableFirstOrDefault(t, predicate, defaultObject, defaultIdx)
    local obj, i = tableFirst(t, predicate)

    if obj == nil then
        return defaultObject, defaultIdx
    end

    return obj, i
end


function tableMin(t, isLessFunc)
    local minIdx = 1
    for i, v in ipairs(t) do
        if not isLessFunc(t[minIdx], v) then
            minIdx = i
        end
    end

    return t[minIdx], minIdx
end


function tableMax(t, isGreaterFunc)
    local maxIdx = 1
    for i, v in ipairs(t) do
        if not isGreaterFunc(t[maxIdx], v) then
            maxIdx = i
        end
    end

    return t[maxIdx], maxIdx
end


function tableSlice(tbl, first, last)
    local sliced = {}

    for i=first, last or #tbl do
        sliced[#sliced+1] = tbl[i]
    end

    return sliced
end


function tableMove(t, elementOrIndex, newPosition)
    local index
    
    if type(elementOrIndex) == "number" then
        index = elementOrIndex
    else
        for i, v in ipairs(t) do
            if v == elementOrIndex then
                index = i
                break
            end
        end
    end

    if index then
        local movedElement = table.remove(t, index)
        table.insert(t, newPosition, movedElement)
    end
end


function tableForEach(t, f)
    for i, it in ipairs(t) do
        f(it, i)
    end
end


function tableShallowCopy(t)
    local t2 = {}

    for k,v in pairs(t) do
        t2[k] = v
    end

    return t2
end


function tableShuffle(t)
    local ct = tableShallowCopy(t)

    for i=1, #ct do
        local j = math.random(1, #ct)
        local tmp = ct[j]
        ct[j] = ct[i]
        ct[i] = tmp
    end

    return ct
end


function tableReverse(t)
    local rt = {}

    for i=1, #t do
        rt[#t - i + 1] = t[i]
    end

    return rt
end


function tableFlatten(t)
    local out = {}
    for _, innerT in ipairs(t) do
        if isArray(innerT) then
            for _, v in ipairs(innerT) do
                out[#out + 1] = v
            end
        else
            out[#out + 1] = innerT
        end
    end

    return out
end


function tablePack(...)
    return { n = select("#", ...), ... }
end


function tableAny(t, condition)
    for i, v in ipairs(t) do
        if condition(v, i) then
            return true
        end
    end

    return false
end

function tableAppendMany(t, what)
    for i=1,#what do
        table.insert(t, what[i])
    end
end


function toCollection(t)
    t = t or {}
    local wrapper = { 

        src = tableShallowCopy(t),

        toArray = function(self)
            return tableShallowCopy(self.src)
        end,

        count = function(self, predicate)
            if not predicate then
                return #self.src
            end

            return tableCount(self.src, predicate)
        end,

        transform = function(self, transfromFunction)
            return toCollection(tableTransform(self.src, transfromFunction))
        end,

        distinct = function(self)
            local result = {}
            for _, v in ipairs(self.src) do
                result[v] = true
            end

            local fields = tableFieldsToArray(result)
            return toCollection(tableTransform(fields, function(it) return it.key end))

        end,

        filter = function(self, predicate)
            return toCollection(tableFilter(self.src, predicate))
        end,

        contains = function(self, predicate)
            return tableContains(self.src, predicate)
        end,

        first = function(self, predicate)
            if not predicate then
                return self.src[1]
            end

            return tableFirst(self.src, predicate)
        end,

        forEach = function(self, action)
            tableForEach(self.src, action)
        end,

        skip = function(self, count)
            return toCollection(tableSlice(self.src, count + 1))
        end,

        equals = function(self, otherCollection)
            if #self.src == 0 and #otherCollection.src == 0 then
                return true
            elseif #self.src == 0 and #otherCollection.src ~= 0 then
                return false
            elseif #self.src ~= 0 and #otherCollection.src == 0 then
                return false
            end

            for i, v in ipairs(self.src) do
                if self.src[i] ~= otherCollection.src[i] then
                    return false
                end
            end

            return true
        end
    }

    return wrapper
end