<?php

namespace Tests\Unit;

use App\Support\PhoneNumber;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class PhoneNumberTest extends TestCase
{
    #[DataProvider('validNumbers')]
    public function test_valid_numbers_are_normalized(string $input): void
    {
        $this->assertSame('+245955123456', PhoneNumber::normalize($input));
    }

    public static function validNumbers(): array
    {
        return [['955123456'], ['955 12 34 56'], ['+245 955 12 34 56'], ['00245955123456'], ['+245-955-123-456']];
    }

    #[DataProvider('invalidNumbers')]
    public function test_invalid_numbers_are_rejected(?string $input): void
    {
        $this->assertNull(PhoneNumber::normalize($input));
    }

    public static function invalidNumbers(): array
    {
        return [[null], [''], ['12345'], ['+33612345678'], ['+245855123456'], ['9551234567']];
    }
}
