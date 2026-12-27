<?php

declare(strict_types=1);

return [
    'stubs' => [
        // Only for the editor: these tell it that Symfony's form classes are generic.
        // Psalm and PHPStan don't need this, their Symfony plugins already know it.
        'vendor/phpstan/phpstan-symfony/stubs/Symfony/Component/Form',
    ],
];
