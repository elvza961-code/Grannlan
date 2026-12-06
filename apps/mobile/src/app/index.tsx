import { MAX_DISTANCE_KM, STARTING_POINTS } from '@grannlan/shared';
import { StyleSheet, Text, View } from 'react-native';
import { t } from '@/i18n';
import { isSupabaseConfigured } from '@/lib/env';

/** Placeholder home screen. Replaced by the real browse screen. */
export default function Home() {
  const s = t();
  return (
    <View style={styles.container}>
      <Text style={styles.title}>{s.appName}</Text>
      <Text style={styles.body}>{s.tagline}</Text>
      <Text style={styles.body}>{s.startingPoints(STARTING_POINTS)}</Text>
      <Text style={styles.body}>{s.maxDistance(MAX_DISTANCE_KM)}</Text>
      {!isSupabaseConfigured && (
        <Text testID="env-warning" style={styles.warning}>
          Supabase is not configured. Copy apps/mobile/.env.example to apps/mobile/.env.
        </Text>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 8, padding: 24 },
  title: { fontSize: 32, fontWeight: '700' },
  body: { fontSize: 16, textAlign: 'center' },
  warning: { marginTop: 16, color: '#b45309' },
});
