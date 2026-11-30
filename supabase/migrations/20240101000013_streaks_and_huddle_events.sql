-- 1. Add streak tracking columns to profiles
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS streak_count INT DEFAULT 0;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS last_checkin_date DATE;

-- 2. Daily Check-ins Table
CREATE TABLE IF NOT EXISTS public.daily_checkins (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('gym', 'work', 'focus', 'rest')),
  note TEXT,
  checkin_date DATE DEFAULT CURRENT_DATE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  UNIQUE(user_id, checkin_date)
);

ALTER TABLE public.daily_checkins ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Daily checkins are viewable by everyone" ON public.daily_checkins;
CREATE POLICY "Daily checkins are viewable by everyone" ON public.daily_checkins
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Users can create their own checkin" ON public.daily_checkins;
CREATE POLICY "Users can create their own checkin" ON public.daily_checkins
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Trigger to calculate streak on checkin
CREATE OR REPLACE FUNCTION public.handle_daily_checkin()
RETURNS TRIGGER AS $$
DECLARE
  prev_date DATE;
  curr_streak INT;
BEGIN
  SELECT last_checkin_date, streak_count INTO prev_date, curr_streak
  FROM public.profiles WHERE id = NEW.user_id;

  IF prev_date IS NULL THEN
    curr_streak := 1;
  ELSIF prev_date = NEW.checkin_date THEN
    -- Already checked in today, keep current streak
    NULL;
  ELSIF prev_date = NEW.checkin_date - 1 THEN
    -- Consecutive day, increment
    curr_streak := COALESCE(curr_streak, 0) + 1;
  ELSE
    -- Streak broken, reset to 1
    curr_streak := 1;
  END IF;

  UPDATE public.profiles
  SET streak_count = curr_streak,
      last_checkin_date = NEW.checkin_date
  WHERE id = NEW.user_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_daily_checkin_created ON public.daily_checkins;
CREATE TRIGGER on_daily_checkin_created
  AFTER INSERT ON public.daily_checkins
  FOR EACH ROW EXECUTE FUNCTION public.handle_daily_checkin();

-- 3. Huddle Events Table
CREATE TABLE IF NOT EXISTS public.huddle_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  huddle_id UUID REFERENCES public.huddles(id) ON DELETE CASCADE NOT NULL,
  creator_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  location TEXT,
  event_time TIMESTAMP WITH TIME ZONE NOT NULL,
  is_pinned BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

ALTER TABLE public.huddle_events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Huddle events are viewable by everyone" ON public.huddle_events;
CREATE POLICY "Huddle events are viewable by everyone" ON public.huddle_events
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can create huddle events" ON public.huddle_events;
CREATE POLICY "Authenticated users can create huddle events" ON public.huddle_events
  FOR INSERT WITH CHECK (auth.uid() = creator_id);

DROP POLICY IF EXISTS "Creators can update their events" ON public.huddle_events;
CREATE POLICY "Creators can update their events" ON public.huddle_events
  FOR UPDATE USING (auth.uid() = creator_id);

DROP POLICY IF EXISTS "Creators can delete their events" ON public.huddle_events;
CREATE POLICY "Creators can delete their events" ON public.huddle_events
  FOR DELETE USING (auth.uid() = creator_id);

-- 4. Huddle Event RSVPs
CREATE TABLE IF NOT EXISTS public.huddle_event_rsvps (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  event_id UUID REFERENCES public.huddle_events(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  UNIQUE(event_id, user_id)
);

ALTER TABLE public.huddle_event_rsvps ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Event RSVPs are viewable by everyone" ON public.huddle_event_rsvps;
CREATE POLICY "Event RSVPs are viewable by everyone" ON public.huddle_event_rsvps
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Users can RSVP to events" ON public.huddle_event_rsvps;
CREATE POLICY "Users can RSVP to events" ON public.huddle_event_rsvps
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can cancel their RSVP" ON public.huddle_event_rsvps;
CREATE POLICY "Users can cancel their RSVP" ON public.huddle_event_rsvps
  FOR DELETE USING (auth.uid() = user_id);

-- Enable Realtime replication
ALTER TABLE public.daily_checkins REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE public.daily_checkins;

ALTER TABLE public.huddle_events REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE public.huddle_events;

ALTER TABLE public.huddle_event_rsvps REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE public.huddle_event_rsvps;
