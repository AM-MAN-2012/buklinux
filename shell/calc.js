.pragma library
// 계산기 식 풀이 (eval 을 쓰지 않음). 잘못된 식이면 null
function evaluate(text) {
    const s = text.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\s|,/g, "")
    const tokens = s.match(/\d*\.?\d+(e[+-]?\d+)?|\d+\.|[-+*\/%()]/g)
    if (!tokens || tokens.join("") !== s) return null
    let at = 0
    function sum() {
        let v = product()
        while (tokens[at] === "+" || tokens[at] === "-") {
            const op = tokens[at++], r = product()
            v = op === "+" ? v + r : v - r
        }
        return v
    }
    function product() {
        let v = unary()
        while (tokens[at] === "*" || tokens[at] === "/") {
            const op = tokens[at++], r = unary()
            v = op === "*" ? v * r : v / r
        }
        return v
    }
    function unary() {
        if (tokens[at] === "-") { at++; return -unary() }
        if (tokens[at] === "+") { at++; return unary() }
        let v = atom()
        while (tokens[at] === "%") { at++; v /= 100 }
        return v
    }
    function atom() {
        const t = tokens[at++]
        if (t === "(") {
            const v = sum()
            // 닫는 괄호를 빼먹고 = 를 눌러도 계산
            if (tokens[at] === ")") at++
            else if (at < tokens.length) throw 0
            return v
        }
        if (t === undefined || !/^[\d.]/.test(t)) throw 0
        return Number(t)
    }
    try {
        const v = sum()
        return at === tokens.length && isFinite(v) ? v : null
    } catch (e) { return null }
}
// 0.1+0.2 가 0.30000000000000004 로 보이지 않게 12자리에서 반올림
function show(v) { return String(Number(v.toPrecision(12))) }
