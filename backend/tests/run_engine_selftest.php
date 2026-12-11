<?php

/*
 * Menjalankan tests/Unit/CekDuluEngineTest.php TANPA composer/vendor,
 * memakai shim kecil untuk test()/expect()/collect()/env().
 *
 *   php tests/run_engine_selftest.php
 */

spl_autoload_register(function (string $class) {
    $map = ['App\\' => __DIR__.'/../app/', 'Tests\\' => __DIR__.'/'];
    foreach ($map as $prefix => $dir) {
        if (str_starts_with($class, $prefix)) {
            $file = $dir.str_replace('\\', '/', substr($class, strlen($prefix))).'.php';
            if (is_file($file)) {
                require $file;
            }
        }
    }
});

if (! function_exists('env')) {
    function env(string $key, mixed $default = null): mixed
    {
        $v = getenv($key);

        return $v === false ? $default : $v;
    }
}

final class ShimCollection
{
    public function __construct(private array $items) {}

    public function keyBy(string $key): array
    {
        $out = [];
        foreach ($this->items as $i) {
            $out[$i[$key]] = $i;
        }

        return $out;
    }

    public function pluck(string $key): self
    {
        return new self(array_map(fn ($i) => $i[$key], $this->items));
    }

    public function all(): array
    {
        return $this->items;
    }
}

function collect(array $items): ShimCollection
{
    return new ShimCollection($items);
}

final class ShimExpectation
{
    public function __construct(private mixed $value) {}

    private function fail(string $msg): never
    {
        throw new RuntimeException($msg.' — nilai: '.var_export($this->value, true));
    }

    public function and(mixed $value): self
    {
        return new self($value);
    }

    public function toBe(mixed $expected): self
    {
        if ($this->value !== $expected) {
            $this->fail('Diharapkan '.var_export($expected, true));
        }

        return $this;
    }

    public function toBeNull(): self
    {
        return $this->toBe(null);
    }

    public function toBeTrue(): self
    {
        return $this->toBe(true);
    }

    public function toBeFalse(): self
    {
        return $this->toBe(false);
    }

    public function toBeGreaterThanOrEqual(int|float $n): self
    {
        if (! ($this->value >= $n)) {
            $this->fail("Diharapkan >= {$n}");
        }

        return $this;
    }

    public function toContain(mixed $needle): self
    {
        if (! in_array($needle, (array) $this->value, true)) {
            $this->fail('Diharapkan memuat '.var_export($needle, true));
        }

        return $this;
    }
}

function expect(mixed $value): ShimExpectation
{
    return new ShimExpectation($value);
}

$tests = [];
function test(string $name, Closure $fn): void
{
    global $tests;
    $tests[$name] = $fn;
}

require __DIR__.'/Unit/CekDuluEngineTest.php';
require __DIR__.'/Unit/AssistantTest.php';

$failed = 0;
foreach ($tests as $name => $fn) {
    try {
        $fn();
        echo "  ✓ {$name}\n";
    } catch (Throwable $e) {
        $failed++;
        echo "  ✗ {$name}\n    {$e->getMessage()} ({$e->getFile()}:{$e->getLine()})\n";
    }
}

echo "\n".(count($tests) - $failed).'/'.count($tests)." lulus\n";
exit($failed > 0 ? 1 : 0);
