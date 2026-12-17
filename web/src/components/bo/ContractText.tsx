// Texte du contrat vendeur (titres « ## », listes « - », paragraphes), sans HTML venant de l'API.
export function ContractText({ body }: { body: string }) {
  const blocks: React.ReactNode[] = [];
  let list: string[] = [];
  const flush = () => {
    if (list.length) blocks.push(<ul key={`l${blocks.length}`}>{list.map((li, i) => <li key={i}>{li}</li>)}</ul>);
    list = [];
  };
  for (const raw of body.split('\n')) {
    const line = raw.trim();
    if (line.startsWith('- ')) { list.push(line.slice(2)); continue; }
    flush();
    if (!line) continue;
    if (line.startsWith('## ')) blocks.push(<h3 key={`h${blocks.length}`}>{line.slice(3)}</h3>);
    else blocks.push(<p key={`p${blocks.length}`}>{line}</p>);
  }
  flush();
  return <div className="bo-contract-text">{blocks}</div>;
}
