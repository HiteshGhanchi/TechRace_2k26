export interface Team {
  name: string,
  members: string;
  state: string;
  current_clue_no: number;
  last_lat: number;
  last_lng: number;
  score: number;
  balance: number;
  prev_clue_solved_timestamp: string;
}
