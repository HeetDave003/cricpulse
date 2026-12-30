import React from 'react';
import { Plus, Pencil, Trash2, MapPin, Users } from 'lucide-react';
import type { SavedTeam } from '../types';

interface TeamsManagerProps {
  teams: SavedTeam[];
  isSignedIn: boolean;
  onAddTeam: () => void;
  onEditTeam: (team: SavedTeam) => void;
  onDeleteTeam: (team: SavedTeam) => void;
  onQuickMatch: (team: SavedTeam) => void;
  onSignIn: () => void;
}

export const TeamsManager: React.FC<TeamsManagerProps> = ({
  teams,
  isSignedIn,
  onAddTeam,
  onEditTeam,
  onDeleteTeam,
  onQuickMatch,
  onSignIn
}) => {
  return (
    <div className="panel-card">
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
        <div>
          <h2 className="section-heading">My Teams & Squads</h2>
          <p className="muted-note">
            Save custom team names, jersey colors, short codes, and player rosters to reuse in any live match.
          </p>
        </div>
        <button
          type="button"
          className="btn btn-primary"
          onClick={isSignedIn ? onAddTeam : onSignIn}
        >
          <Plus size={16} aria-hidden="true" />
          {isSignedIn ? 'Add New Team' : 'Sign In to Save Teams'}
        </button>
      </div>

      {!isSignedIn ? (
        <div className="inline-banner">
          <span>Sign in with Google to save and reuse your custom cricket teams across tournaments.</span>
          <button type="button" className="btn btn-sm btn-accent" onClick={onSignIn}>
            Sign In with Google
          </button>
        </div>
      ) : teams.length === 0 ? (
        <div className="inline-banner">
          <span>No saved teams yet. Add your first team to pick it instantly when creating a match.</span>
          <button type="button" className="btn btn-sm btn-primary" onClick={onAddTeam}>
            Create Team
          </button>
        </div>
      ) : (
        <div className="cards-grid">
          {teams.map((team) => (
            <article key={team.id} className="entity-card">
              <div className="entity-card-head">
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', minWidth: 0 }}>
                  <div
                    className="team-crest sm"
                    style={{ ['--badge-bg' as string]: team.color }}
                    aria-hidden="true"
                  >
                    {team.shortName.slice(0, 3)}
                  </div>
                  <div style={{ minWidth: 0 }}>
                    <h3 className="entity-card-title">{team.name}</h3>
                    <div className="meta-text">
                      <MapPin size={12} aria-hidden="true" />
                      {team.homeGround || 'Home ground not set'}
                    </div>
                  </div>
                </div>
                <div style={{ display: 'flex', gap: '0.35rem' }}>
                  <button
                    type="button"
                    className="btn btn-icon btn-sm"
                    onClick={() => onEditTeam(team)}
                    aria-label={`Edit ${team.name}`}
                  >
                    <Pencil size={14} aria-hidden="true" />
                  </button>
                  <button
                    type="button"
                    className="btn btn-icon btn-sm btn-danger"
                    onClick={() => onDeleteTeam(team)}
                    aria-label={`Delete ${team.name}`}
                  >
                    <Trash2 size={14} aria-hidden="true" />
                  </button>
                </div>
              </div>

              <div className="meta-text">
                <Users size={13} aria-hidden="true" />
                {team.players.length} squad player{team.players.length === 1 ? '' : 's'}
              </div>

              {team.players.length > 0 && (
                <div className="player-tags">
                  {team.players.slice(0, 8).map((p) => (
                    <span key={p} className="player-tag">
                      {p}
                    </span>
                  ))}
                  {team.players.length > 8 && (
                    <span className="player-tag">+{team.players.length - 8} more</span>
                  )}
                </div>
              )}

              <button
                type="button"
                className="btn btn-sm"
                onClick={() => onQuickMatch(team)}
              >
                Start Match With {team.shortName}
              </button>
            </article>
          ))}
        </div>
      )}
    </div>
  );
};
