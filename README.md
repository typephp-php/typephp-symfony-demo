# TypePHP Symfony demo

[![Checks](https://github.com/typephp-php/typephp-symfony-demo/actions/workflows/checks.yaml/badge.svg)](https://github.com/typephp-php/typephp-symfony-demo/actions/workflows/checks.yaml)
[![PHPStan max](https://img.shields.io/badge/PHPStan-max-brightgreen.svg)](phpstan.neon)
[![Type coverage](https://shepherd.dev/github/typephp-php/typephp-symfony-demo/coverage.svg)](https://shepherd.dev/github/typephp-php/typephp-symfony-demo)
[![Psalm level](https://shepherd.dev/github/typephp-php/typephp-symfony-demo/level.svg)](https://shepherd.dev/github/typephp-php/typephp-symfony-demo)

A small blog that shows what a [Symfony](https://symfony.com) app looks like when its classes are written in [TypePHP](https://typephp.dev/lang/) (`.tphp`).
It uses only standard Symfony and Doctrine features.

```php
final class PostRepository(ManagerRegistry $registry)
    extends ServiceEntityRepository<Post>($registry, Post::class)
{
    public function findLatest(positive-int $limit = 10): list<Post> =>
        $this->findBy([], ['id' => 'DESC'], $limit);
}
```

## Start

You need PHP 8.4.1 or newer with the `pdo_sqlite` extension (`php8.4-sqlite3` or similar on Debian and Ubuntu), Composer and the
[Symfony CLI](https://symfony.com/download). There is no database server: the data is in `var/data.db`.

```bash
composer install
symfony console doctrine:migrations:migrate
symfony console doctrine:fixtures:load
symfony serve
```

`doctrine:fixtures:load` adds sample posts. It deletes all existing data first.

### Docker

Or run it with Docker. Both containers run as non-root (`nginx` and `www-data`), using configs in [`docker/`](docker/):

- **Nginx** (`nginxinc/nginx-unprivileged`) serves `public/` and reverse-proxies PHP requests over FastCGI.
- **PHP-FPM** runs the app (JIT in dev, AOT `dist/` + OPcache JIT in prod).
- **Supervisor** watches and manages the `php-fpm` master process.

The dev stack migrates and seeds sample posts automatically on first start:

```bash
# Development (TypePHP JIT, http://localhost:8000)
docker compose up --build

# Run tests or static checks inside the dev container
docker compose run --rm -e APP_ENV=test app php -d memory_limit=-1 vendor/bin/phpunit
docker compose run --rm app php vendor/bin/tphp check --tool=phpstan

# Production (AOT dist/ + OPcache JIT, http://localhost:8080)
APP_SECRET=your-secret docker compose --profile prod up --build app-prod nginx-prod
```

The production database starts empty: migrations run, but no sample posts are loaded.

Log in as `admin` / `admin` to create and edit posts, or as `user` / `user` to see what a normal user can do.

## What to look at

| File | What it shows |
|---|---|
| [`src/Entity/Post.tphp`](src/Entity/Post.tphp) | Exact types on properties, and a generic `Collection<int, Comment>` |
| [`src/Repository/PostRepository.tphp`](src/Repository/PostRepository.tphp) | Clean primary constructor syntax forwarding to a generic parent class, `positive-int` and `list<Post>` |
| [`src/Form/PostType.tphp`](src/Form/PostType.tphp) | A form that creates and edits a post, see [Forms](#forms) |
| [`src/Form/CommentType.tphp`](src/Form/CommentType.tphp) | A form that only creates comments, which have `readonly` properties |
| [`src/Security/PostVoter.tphp`](src/Security/PostVoter.tphp) | A type alias, and a voter with exact parameter types |
| [`src/Service/PostExporter`](src/Service/PostExporter) | Tagged services: each export format is one class |
| [`src/DataFixtures/PostFixtures.tphp`](src/DataFixtures/PostFixtures.tphp) | A list of array shapes |

To add an export format, create a class in `src/Service/PostExporter/Format` that implements
[`PostExporterInterface`](src/Contract/PostExporterInterface.tphp). Its link appears by itself.

## Forms

[`PostType`](src/Form/PostType.tphp) uses two lesser-known form features to create and update a post,
[`empty_data`](https://symfony.com/doc/current/forms.html#forms-empty-data-closure) and
[`setter`](https://symfony.com/doc/current/reference/forms/types/form.html#setter):

```php
// creates the post, only for a new one
$resolver->setDefault('empty_data', $this->createPost(...));

// changes the title, and ignores null when the field is empty
$builder->add('title', TextType::class, [
    'setter' => $this->updateTitle(...),
]);
```

So a `Post` always has a title and content, even when the user submits an empty form.

## Checks

The code passes PHPStan at level `max` and Psalm at level 1. Both run through `tphp check`, because they can't read `.tphp` files themselves:

```bash
vendor/bin/tphp check --tool=phpstan
vendor/bin/tphp check --tool=psalm
```

You only need one of them. To run the `.tphp` PHPUnit test suite, run `vendor/bin/phpunit`. To format the code, run `vendor/bin/tphp fmt src tests`.

## Good to know

- `src/Kernel.php` and `migrations/` are plain PHP, because Symfony and Doctrine only load those as `.php`.
- [`phpunit.xml`](phpunit.xml) sets `suffix="Test.tphp"` on `<directory>tests</directory>` (and `suffix=".tphp"` on coverage `<source>`) so PHPUnit discovers `.tphp` test files directly.
- [`typephp/lang-symfony-bundle`](https://github.com/typephp-php/typephp-lang-symfony-bundle) registers the `.tphp` classes as services. [`config/packages/typephp.yaml`](config/packages/typephp.yaml) limits DI scanning to `src/` so test classes and fixtures in `tests/` aren't registered as services, while [`typephp.php`](typephp.php) lists both `src/**` and `tests/**` so TypePHP recognizes `.tphp` test files for checks and formatting.
- Symfony's form classes aren't generic by themselves. For the editor, `typephp.php` lists the stubs that make them generic.
- For production, see [CLI, AOT Builds & Deployments](https://typephp.dev/lang/docs/toolchain/cli-and-builds).
- TypePHP Lang on GitHub: [typephp-php/lang](https://github.com/typephp-php/lang)

## Licence

[MIT](LICENSE)
