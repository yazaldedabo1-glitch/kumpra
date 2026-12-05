<?php

namespace App\Enums;

enum UserRole: string
{
    case Customer = 'customer';
    case Seller = 'seller';
    case Courier = 'courier';
    case Admin = 'admin';
}
