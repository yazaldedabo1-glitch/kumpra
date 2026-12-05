<?php

namespace App\Providers;

use App\Contracts\SmsSender;
use App\Services\Otp\OtpDispatcher;
use App\Services\Otp\SmsOtpChannel;
use App\Services\Otp\WhatsAppOtpChannel;
use App\Services\Sms\EsmsAfricaSmsSender;
use App\Services\Sms\LogSmsSender;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(SmsSender::class, fn () => match (config('kumpra.sms.driver')) {
            'esmsafrica' => new EsmsAfricaSmsSender(config('services.esmsafrica')),
            default => new LogSmsSender,
        });

        $this->app->bind(OtpDispatcher::class, fn ($app) => new OtpDispatcher(
            collect(config('kumpra.otp.channels'))
                ->mapWithKeys(fn (string $name) => [$name => match ($name) {
                    'whatsapp' => new WhatsAppOtpChannel(config('services.whatsapp')),
                    'sms' => new SmsOtpChannel($app->make(SmsSender::class)),
                    default => throw new InvalidArgumentException("Canal OTP inconnu : {$name}"),
                }])
                ->all()
        ));
    }

    public function boot(): void
    {
        // protection anti-abus des endpoints d'authentification, par adresse IP
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(10)->by($request->ip()));
    }
}
