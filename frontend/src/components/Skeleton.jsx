// Grey placeholder cards shown while a page is loading.
// <Skeleton /> inside a page, or <Skeleton page /> to replace a whole page.
export default function Skeleton({ rows = 3, page = false }) {
  const content = (
    <div role="status" aria-label="Loading">
      {Array.from({ length: rows }, (_, i) => (
        <div className="card skeleton-card" key={i} aria-hidden="true">
          <div className="sk sk-title" />
          <div className="sk sk-line" />
          <div className="sk sk-line short" />
        </div>
      ))}
    </div>
  );
  return page ? <div className="container">{content}</div> : content;
}