<?php

namespace App\Enums;

enum OrderItemStatus: string
{
    case Pending = 'pending'; // en attente du vendeur
    case Confirmed = 'confirmed'; // le vendeur a accepté
    case Ready = 'ready'; // prêt à être récupéré par le livreur
    case Delivered = 'delivered';
    case Cancelled = 'cancelled';
}
