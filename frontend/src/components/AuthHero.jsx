export default function AuthHero({ subtitle }) {
  return (
    <div className="auth-hero">
      <div className="auth-mark" aria-hidden="true">
        <span /><span /><span />
      </div>
      <p>{subtitle}</p>
    </div>
  );
}