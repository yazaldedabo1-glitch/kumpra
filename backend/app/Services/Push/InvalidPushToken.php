<?php

namespace App\Services\Push;

use RuntimeException;

/** Le jeton du téléphone n'existe plus chez FCM : on le supprime. */
class InvalidPushToken extends RuntimeException {}
