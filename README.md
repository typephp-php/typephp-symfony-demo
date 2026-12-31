# TypePHP Symfony demo

[![Checks](https://github.com/typephp-php/typephp-symfony-demo/actions/workflows/checks.yaml/badge.svg)](https://github.com/typephp-php/typephp-symfony-demo/actions/workflows/checks.yaml)
[![PHPStan max](https://img.shields.io/badge/PHPStan-max-brightgreen.svg)](phpstan.neon)
[![Type coverage](https://shepherd.dev/github/typephp-php/typephp-symfony-demo/coverage.svg)](https://shepherd.dev/github/typephp-php/typephp-symfony-demo)
[![Psalm level](https://shepherd.dev/github/typephp-php/typephp-symfony-demo/level.svg)](https://shepherd.dev/github/typephp-php/typephp-symfony-demo)

A small blog that shows what a [Symfony](https://symfony.com) app looks like when its classes are written in [TypePHP](https://typephp.dev/lang/) (`.tphp`).
It uses only standard Symfony and Doctrine features. TypePHP Lang is on GitHub: [typephp-php/lang](https://github.com/typephp-php/lang).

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
| [`src/DataFixtures/PostFixtures.tphp`](src/DataFixtures/PostFixtures.tphp) | A type alias for an array shape |

To add an export format, create a class in `src/Service/PostExporter/Format` that implements
[`PostExporterInterface`](src/Contract/PostExporterInterface.tphp). Its link appears by itself.

### Forms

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

### Types are checked at runtime too

PHPStan and Psalm find a wrong type before you run the code. If one still gets through, for example from user input, TypePHP stops it while the app runs:

```php
new Post('', 'Some content');
// TypeError: App\Entity\Post::__construct(): Argument $title must be of type non-empty-string, empty string ('') given
```

To turn this off, set `enabled` to `false` in [`typephp.php`](typephp.php).

## Checks and tests

```bash
vendor/bin/tphp check --tool=phpstan   # or --tool=psalm, you only need one
symfony php vendor/bin/phpunit         # tests
vendor/bin/tphp fmt src tests          # format the code
```

- The code passes PHPStan at level `max` and Psalm at level 1. Both run through `tphp check`, because they can't read `.tphp` files themselves.
- [`php.ini`](php.ini) has PHP settings for development. Only the Symfony CLI reads it. With plain `vendor/bin/phpunit`, PHPUnit may warn about your PHP settings and fail.
- [`phpunit.xml`](phpunit.xml) sets `suffix="Test.tphp"` on `<directory>tests</directory>` (and `suffix=".tphp"` on coverage `<source>`) so PHPUnit discovers `.tphp` test files directly.

## Good to know

- `src/Kernel.php` and `migrations/` are plain PHP, because Symfony and Doctrine only load those as `.php`.
- [`typephp/lang-symfony-bundle`](https://github.com/typephp-php/typephp-lang-symfony-bundle) registers the `.tphp` classes as services. [`config/packages/typephp.yaml`](config/packages/typephp.yaml) limits DI scanning to `src/` so test classes and fixtures in `tests/` aren't registered as services, while [`typephp.php`](typephp.php) lists both `src/**` and `tests/**` so TypePHP recognizes `.tphp` test files for checks and formatting.
- Symfony's form classes aren't generic by themselves. For the editor, `typephp.php` lists the stubs that make them generic.
- For production, see [CLI, AOT Builds & Deployments](https://typephp.dev/lang/docs/toolchain/cli-and-builds).

## Licence

[MIT](LICENSE)
