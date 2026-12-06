<?php

declare(strict_types=1);

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    /**
     * @var array<string, string>
     */
    protected $defaultHeaders = ['Accept-Language' => 'fr'];
}
