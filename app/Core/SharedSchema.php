<?php
namespace App\Core;

use PDO;

/**
 * Maps the application's logical table names to one organization's physical
 * namespace. The platform registry always uses a separate, unwrapped PDO.
 */
final class SharedSchema
{
    private array $tables = [];

    public function __construct(PDO $pdo, private readonly string $prefix)
    {
        if (!preg_match('/^(?:trial_(?:orchard|copper)_|resto_t_[a-f0-9]{12}_)$/D', $prefix)) {
            throw new \LogicException('Invalid organization table namespace');
        }
        $query = $pdo->prepare("SELECT TABLE_NAME FROM information_schema.TABLES
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE' AND LEFT(TABLE_NAME, ?) = ?");
        $query->execute([strlen($prefix), $prefix]);
        foreach ($query->fetchAll(PDO::FETCH_COLUMN) as $physical) {
            $logical = substr($physical, strlen($prefix));
            if (preg_match('/^[a-z][a-z0-9_]*$/D', $logical)) {
                $this->tables[$logical] = $physical;
            }
        }
        if (!isset($this->tables['users'], $this->tables['roles'], $this->tables['orders'])) {
            throw new \RuntimeException('Organization tables are missing');
        }
    }

    public function table(string $logical): ?string
    {
        return $this->tables[$logical] ?? null;
    }

    public function rewrite(string $sql): string
    {
        if (!preg_match('/^\s*(?:SELECT|WITH|INSERT|UPDATE|DELETE|REPLACE|SHOW\s+COLUMNS)\b/i', $sql)) {
            throw new \LogicException('Unsupported shared-schema statement');
        }
        $tokens = <<<'REGEX'
~'(?:\\.|''|[^'\\])*'|"(?:\\.|""|[^"\\])*"|`(?:``|[^`])*`|[a-zA-Z_][a-zA-Z0-9_$]*|/\*[^*]*\*+(?:[^/*][^*]*\*+)*/|--(?=\s)[^\r\n]*|\#[^\r\n]*|;~s
REGEX;
        $previous = '';
        $result = preg_replace_callback($tokens, function (array $match) use (&$previous): string {
            $token = $match[0];
            if ($token[0] === "'" || $token[0] === '"') {
                return $token;
            }
            if ($token === ';' || preg_match('/^\/\*[!+M]|^--|^#/i', $token)) {
                throw new \LogicException('Unsupported shared-schema SQL syntax');
            }
            if (str_starts_with($token, '/*')) {
                return ' ';
            }
            $identifier = strtolower(trim($token, '`'));
            if (preg_match('/^(?:trial_|resto_t_)/', $identifier)
                || in_array($identifier, ['organizations', 'manager_invites', 'information_schema',
                    'performance_schema', 'mysql', 'sys'], true)) {
                throw new \LogicException('Physical and platform identifiers are unavailable to tenant queries');
            }
            $alias = $previous === 'as';
            $previous = $identifier;
            return !$alias && isset($this->tables[$identifier]) ? '`' . $this->tables[$identifier] . '`' : $token;
        }, $sql);
        if ($result === null) {
            throw new \LogicException('Could not scope SQL statement');
        }
        return $result;
    }
}
