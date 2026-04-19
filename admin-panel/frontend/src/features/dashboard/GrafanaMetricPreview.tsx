import { useMemo } from 'react';
import { ExternalLink } from 'lucide-react';

type MetricPreviewProps = {
  title: string;
  dashboardUid: string;
  panelId: number;
  grafanaUrl: string;
  href: string;
  dashboardSlug?: string;
  value?: string | number;
};

function GrafanaMetricPreview({ title, dashboardUid, panelId, grafanaUrl: _grafanaUrl, href, dashboardSlug = 'preview', value }: MetricPreviewProps) {
  const iframeUrl = useMemo(() => {
    const params = new URLSearchParams({
      orgId: '1',
      panelId: String(panelId),
      from: 'now-30m',
      to: 'now',
      refresh: '10s',
      theme: 'light',
      kiosk: 'tv'
    });

    return `/grafana/d-solo/${dashboardUid}/${dashboardSlug}?${params.toString()}`;
  }, [dashboardUid, panelId, dashboardSlug]);

  return (
    <article className="group rounded-2xl border border-border bg-white shadow-sm overflow-hidden transition hover:shadow-md">
      <div className="relative aspect-video bg-gradient-to-br from-accent/10 to-accent/5 overflow-hidden">
        <iframe
          src={iframeUrl}
          title={`Панель Grafana: ${title}`}
          className="h-full w-full border-0"
          loading="lazy"
          referrerPolicy="no-referrer"
        />
        {value ? (
          <div className="pointer-events-none absolute right-2 top-2 rounded-md bg-white/80 px-2 py-1 text-xs font-semibold text-accent shadow-sm backdrop-blur">
            {value}
          </div>
        ) : null}
      </div>

      <div className="p-4">
        <div className="flex items-start justify-between gap-2">
          <div className="flex-1">
            <p className="text-sm font-medium text-gray-900">{title}</p>
            <p className="mt-1 text-xs text-gray-600">Live-превью панели Grafana</p>
          </div>
          <a
            href={href}
            target="_blank"
            rel="noopener noreferrer"
            className="flex-shrink-0 rounded-lg bg-accent/10 p-2 text-accent hover:bg-accent/20 transition"
            title="Открыть в Grafana"
          >
            <ExternalLink className="h-4 w-4" />
          </a>
        </div>
      </div>
    </article>
  );
}

export { GrafanaMetricPreview };
