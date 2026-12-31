<?php

declare(strict_types=1);

return [
    /**
     * If you dont want to enforce runtime type checks on generics, type-arrays, callables.. Set this to false
     */
    'enabled' => true,

    /**
     * Only for the editor: these tell it that Symfony's form classes are generic.
     * Psalm and PHPStan don't need this, their Symfony plugins already know it.
     */
    'stubs' => [
        'vendor/phpstan/phpstan-symfony/stubs/Symfony/Component/Form',
    ],

    'lang' => [
        'paths' => ['src/**', 'tests/**'],
        'fmt' => [
            'primary_constructor_brace' => 'new_line',
        ],
    ],
];
