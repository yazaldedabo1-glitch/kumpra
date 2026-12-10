<?php

namespace App\Providers;

use App\Contracts\OrangeMoneyGateway;
use App\Contracts\PushSender;
use App\Contracts\SmsSender;
use App\Services\Notifications\Notifier;
use App\Services\Otp\OtpDispatcher;
use App\Services\Otp\SmsOtpChannel;
use App\Services\Otp\WhatsAppOtpChannel;
use App\Services\Payments\FakeOrangeMoney;
use App\Services\Payments\OrangeMoneyWebPay;
use App\Services\Push\FcmPushSender;
use App\Services\Push\LogPushSender;
use App\Services\Sms\EsmsAfricaSmsSender;
use App\Services\Sms\LogSmsSender;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(OrangeMoneyGateway::class, fn () => match (config('kumpra.payments.orange_money_driver')) {
            'orange' => new OrangeMoneyWebPay(config('services.orange_money')),
            default => new FakeOrangeMoney,
        });

        $this->app->bind(SmsSender::class, fn () => match (config('kumpra.sms.driver')) {
            'esmsafrica' => new EsmsAfricaSmsSender(config('services.esmsafrica')),
            default => new LogSmsSender,
        });

        $this->app->bind(PushSender::class, fn () => match (config('kumpra.notifications.push_driver')) {
            'fcm' => new FcmPushSender(config('services.fcm')),
            default => new LogPushSender,
        });

        $this->app->bind(Notifier::class, fn ($app) => new Notifier(
            $app->make(SmsSender::class),
            config('kumpra.notifications.channels'),
            config('services.whatsapp'),
            $app->make(PushSender::class),
        ));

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
        if ($this->app->isProduction()) {
            // jamais de page d'erreur détaillée en production, même si APP_DEBUG=true est oublié
            if (config('app.debug')) {
                config(['app.debug' => false]);
                Log::warning('APP_DEBUG=true ignoré en production : mettez APP_DEBUG=false dans .env.');
            }
            // liens générés (paiement, images…) toujours en HTTPS
            URL::forceHttps();
        }

        // jamais d'Orange Money simulé en production : sans vraie configuration, le moyen de paiement disparaît
        if ($this->app->isProduction() && config('kumpra.payments.orange_money_driver') !== 'orange') {
            config(['kumpra.orders.payment_methods' => array_values(array_diff(config('kumpra.orders.payment_methods'), ['orange_money']))]);
        }

        // protection anti-abus des endpoints d'authentification, par adresse IP
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(10)->by($request->ip()));
    }
}
