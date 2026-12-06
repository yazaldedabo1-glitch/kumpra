// Étoiles de note (lecture seule), demi-étoile comprise.
export function Stars({ value, size = 14 }: { value: number; size?: number }) {
  return (
    <span className="stars" role="img" aria-label={`${value} / 5`}>
      {[1, 2, 3, 4, 5].map((i) => {
        const fill = value >= i ? 100 : value >= i - 0.5 ? 50 : 0;
        return (
          <svg key={i} width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
            <defs>
              <linearGradient id={`s${i}-${fill}`}>
                <stop offset={`${fill}%`} stopColor="currentColor" />
                <stop offset={`${fill}%`} stopColor="transparent" />
              </linearGradient>
            </defs>
            <path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z" fill={`url(#s${i}-${fill})`} stroke="currentColor" strokeWidth="1.5" />
          </svg>
        );
      })}
    </span>
  );
}
