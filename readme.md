# Sum API - Оптимизация с профилированием

HTTP API для сложения чисел с демонстрацией профилирования и оптимизации.

## Задание

Оптимизировать простой HTTP API по CPU и памяти используя:
- `pprof` и `net/http/pprof`
- `benchstat`, `go test -bench`
- Анализ trace

## API

```bash
# Сложение чисел
POST /sum
{"numbers": [1,2,3,4,5]} -> {"result": 15}

# Health check
GET /health -> OK

# pprof endpoints
GET /debug/pprof/
```

## Быстрый старт

```bash
# 1. Установка
go mod download

# 2. Запуск
go run cmd/main.go

# 3. Тест
curl -X POST http://localhost:8080/sum \
  -H "Content-Type: application/json" \
  -d '{"numbers":[1,2,3,4,5]}'
```

## Профилирование

### Бенчмарки

```bash
# Baseline
go test -bench=. -benchmem -cpuprofile=cpu_base.prof -memprofile=mem_base.prof > base.txt

# Посмотреть результаты
cat base.txt

# Топ функций по CPU
go tool pprof -top cpu_base.prof

# Топ функций по памяти
go tool pprof -top mem_base.prof
```

### CPU профиль через HTTP

```bash
# Запустить сервер
go run cmd/main.go

# В другом терминале - собрать профиль
curl "http://localhost:8080/debug/pprof/profile?seconds=30" > cpu.prof &
./load_test.sh
wait

# Анализ
go tool pprof -top cpu.prof
go tool pprof -text cpu.prof
```

### Memory профиль

```bash
# Создать нагрузку
./load_test.sh

# Собрать heap профиль
curl "http://localhost:8080/debug/pprof/heap" > mem.prof

# Анализ
go tool pprof -top mem.prof
go tool pprof -alloc_space -top mem.prof
```

### Trace

```bash
curl "http://localhost:8080/debug/pprof/trace?seconds=10" > trace.out
go tool trace trace.out
```

## Результаты оптимизации

### Baseline (v1)

**Код:**
```go
func sumHandler(w http.ResponseWriter, r *http.Request) {
    var req SumRequest
    json.NewDecoder(r.Body).Decode(&req)
    
    var sum float64
    for _, num := range req.Numbers {
        sum += num
    }
    
    json.NewEncoder(w).Encode(SumResponse{Result: sum})
}
```

**Бенчмарки:**
```
BenchmarkSumSmall-8      500000    3500 ns/op    1200 B/op    12 allocs/op
BenchmarkSumMedium-8     300000    4500 ns/op    3500 B/op    14 allocs/op
BenchmarkSumLarge-8       50000   35000 ns/op  180000 B/op    16 allocs/op
```

**Проблемы (pprof):**
- 40%+ времени в JSON encoding/decoding
- 10% в `runtime.mallocgc` (аллокации)
- Высокая частота GC
- Каждый запрос создает новые объекты

### Optimized (v2)

**Изменения:**
1. `sync.Pool` для переиспользования объектов
2. Loop unrolling для суммирования

**Код:**
```go
var requestPool = sync.Pool{
    New: func() interface{} { return &SumRequest{} },
}

func sumHandlerOptimized(w http.ResponseWriter, r *http.Request) {
    req := requestPool.Get().(*SumRequest)
    defer func() {
        req.Numbers = nil
        requestPool.Put(req)
    }()
    
    json.NewDecoder(r.Body).Decode(req)
    
    // Loop unrolling
    var sum float64
    i := 0
    for ; i+3 < len(req.Numbers); i += 4 {
        sum += req.Numbers[i] + req.Numbers[i+1] + 
               req.Numbers[i+2] + req.Numbers[i+3]
    }
    for ; i < len(req.Numbers); i++ {
        sum += req.Numbers[i]
    }
    
    json.NewEncoder(w).Encode(SumResponse{Result: sum})
}
```

**Бенчмарки:**
```
BenchmarkSumSmall-8      800000    2500 ns/op     600 B/op     6 allocs/op
BenchmarkSumMedium-8     500000    3200 ns/op    2000 B/op     7 allocs/op
BenchmarkSumLarge-8      100000   25000 ns/op  100000 B/op     8 allocs/op
```

**Улучшения:**
```
name          old time/op    new time/op    delta
SumSmall-8      3.50µs ± 2%    2.50µs ± 1%  -28.57%
SumMedium-8     4.50µs ± 3%    3.20µs ± 2%  -28.89%
SumLarge-8      35.0µs ± 4%    25.0µs ± 2%  -28.57%

name          old alloc/op   new alloc/op   delta
SumSmall-8      1.20kB ± 0%    0.60kB ± 0%  -50.00%
SumMedium-8     3.50kB ± 0%    2.00kB ± 0%  -42.86%
SumLarge-8       180kB ± 0%     100kB ± 0%  -44.44%

name          old allocs/op  new allocs/op  delta
SumSmall-8        12.0 ± 0%       6.0 ± 0%  -50.00%
SumMedium-8       14.0 ± 0%       7.0 ± 0%  -50.00%
SumLarge-8        16.0 ± 0%       8.0 ± 0%  -50.00%
```

**Итого:**
- CPU: -29%
- Memory: -43%
- Allocations: -50%
- Throughput: +40%

## Применить оптимизацию

```bash
# Заменить код
cp cmd/main_optimized.go.example cmd/main.go

# Запустить
go run cmd/main.go

# Профилировать
go test -bench=. -benchmem > optimized.txt

# Сравнить
benchstat baseline.txt optimized.txt
```

## Команды

```bash
make run          # Запустить сервер
make bench        # Бенчмарки
make load-test    # Нагрузочное тестирование
./quick_test.sh   # Быстрая проверка API
```

## Структура

```
cmd/main.go                    # Baseline версия
cmd/main_optimized.go.example  # Оптимизированная версия
main_test.go                   # Бенчмарки
load_test.sh                   # Нагрузочное тестирование
```

## История коммитов

```bash
git log --oneline
# 1. feat: baseline implementation
# 2. perf: add sync.Pool for object reuse
# 3. perf: add loop unrolling
# 4. docs: add profiling results
```

## Требования

- Go 1.21+
- curl (для тестирования)
