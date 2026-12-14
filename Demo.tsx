import React from 'react';
import {
  Platform,
  Pressable,
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  useColorScheme,
  View,
} from 'react-native';

import { SafeAreaView } from 'react-native-safe-area-context';
import DailymotionPlayerComponent, { DailymotionPlayerRef } from './DailyMotionPlayer';

const KNOWN_ISSUES = [
  'Very low sound from video (regardless of Android simulator volume)',
  'On quality changes video get out of container (seems like View is not redrawing somehow)',
  'After loading video (using loadContent, not normal load), play/pause button is not working',
  'Scroll in context menu when in Scroll/Flat/Flashlist trigger scroll from list not from context menu (maybe related to nestedScroll from Android?)',
  'When entering fullscreen, video pause/unpause some milliseconds',
  'When user exit fullscreen scroll moves',
  'When user exit upsideDown fullscreen video get out of container',
];

type ButtonVariant = 'primary' | 'secondary' | 'danger';

function Demo(): React.JSX.Element {
  const isDarkMode = useColorScheme() === 'dark';
  const colors = isDarkMode ? darkColors : lightColors;
  const styles = React.useMemo(() => createStyles(colors), [colors]);

  const playerRef = React.useRef<DailymotionPlayerRef>(null);

  const ActionButton = ({
    title,
    onPress,
    disabled,
    variant = 'secondary',
    flex,
  }: {
    title: string;
    onPress: () => void;
    disabled?: boolean;
    variant?: ButtonVariant;
    flex?: boolean;
  }) => (
    <Pressable
      onPress={onPress}
      disabled={disabled}
      style={({ pressed }) => [
        styles.button,
        variant === 'primary' && styles.buttonPrimary,
        variant === 'danger' && styles.buttonDanger,
        flex && styles.buttonFlex,
        disabled && styles.buttonDisabled,
        pressed && !disabled && styles.buttonPressed,
      ]}>
      <Text
        style={[
          styles.buttonText,
          variant === 'primary' && styles.buttonTextPrimary,
          variant === 'danger' && styles.buttonTextDanger,
          disabled && styles.buttonTextDisabled,
        ]}
        numberOfLines={1}>
        {title}
      </Text>
    </Pressable>
  );

  const Section = ({ title, children }: { title: string; children: React.ReactNode }) => (
    <View style={styles.section}>
      <Text style={styles.sectionTitle}>{title}</Text>
      <View style={styles.row}>{children}</View>
    </View>
  );

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle={isDarkMode ? 'light-content' : 'dark-content'} />
      <ScrollView contentContainerStyle={styles.scrollContent}>
        <Text style={styles.header}>Dailymotion Player Demo</Text>

        <DailymotionPlayerComponent
          playerRef={playerRef}
          playerId="xtv3w"
          videoId="x8oapzq"
          playerParameters={{
            startTime: 10,
            mute: true,
            loop: true,
            scaleMode: 'fit',
            defaultFullscreenOrientation: 'portrait',
            allowAAID: false,
            allowIDFA: false,
            allowPIP: true,
            customConfig: {
              dynamiciu: 'USERID/12345',
              // ...
            },
          }}
          style={styles.player}
        />

        <Text style={styles.caption}>
          Loaded with (loop: true), auto-starting at 10s, muted. See playerParameters below for
          the controls.
        </Text>

        <View style={styles.card}>
          <Section title="Load">
            <ActionButton
              flex
              variant="primary"
              title="Load video x4w0q6c @ 10s"
              onPress={() => playerRef.current?.loadContent('x4w0q6c', undefined, 10)}
            />
          </Section>

          <Divider styles={styles} />

          <Section title="Playback">
            <ActionButton flex title="Play" onPress={() => playerRef.current?.play()} />
            <ActionButton flex title="Pause" onPress={() => playerRef.current?.pause()} />
          </Section>

          <Section title="Fullscreen orientation">
            <ActionButton flex title="Portrait" onPress={() => playerRef.current?.setFullscreen(true, 'portrait')} />
            <ActionButton flex title="Landscape L" onPress={() => playerRef.current?.setFullscreen(true, 'landscapeLeft')} />
            <ActionButton flex title="Landscape R" onPress={() => playerRef.current?.setFullscreen(true, 'landscapeRight')} />
            <ActionButton flex title="Upside down" onPress={() => playerRef.current?.setFullscreen(true, 'upsideDown')} />
          </Section>

          <Section title="Subtitles">
            <ActionButton flex title="English (Auto)" onPress={() => playerRef.current?.setSubtitles('en-auto')} />
            <ActionButton flex title="Off" onPress={() => playerRef.current?.setSubtitles('off')} />
          </Section>

          <Section title="Quality">
            <ActionButton title="Auto" onPress={() => playerRef.current?.setQuality('auto')} disabled />
            <ActionButton title="1080p" onPress={() => playerRef.current?.setQuality('1080')} />
            <ActionButton title="720p" onPress={() => playerRef.current?.setQuality('720')} />
            <ActionButton title="480p" onPress={() => playerRef.current?.setQuality('480')} />
            <ActionButton title="380p" onPress={() => playerRef.current?.setQuality('380')} />
            <ActionButton title="240p" onPress={() => playerRef.current?.setQuality('240')} />
          </Section>

          <Section title="Seek">
            <ActionButton flex title="Seek to 30s" onPress={() => playerRef.current?.seekTo(30.0)} />
          </Section>

          <Section title="Volume">
            <ActionButton flex title="Mute" onPress={() => playerRef.current?.setMute(true)} />
            <ActionButton flex title="Unmute" onPress={() => playerRef.current?.setMute(false)} />
          </Section>

          <Section title="Playback speed">
            <ActionButton title="0.5x" onPress={() => playerRef.current?.setPlaybackSpeed(0.5)} />
            <ActionButton title="1x" onPress={() => playerRef.current?.setPlaybackSpeed(1)} />
            <ActionButton title="1.5x" onPress={() => playerRef.current?.setPlaybackSpeed(1.5)} />
            <ActionButton title="1.75x" onPress={() => playerRef.current?.setPlaybackSpeed(1.75)} />
            <ActionButton title="2x" onPress={() => playerRef.current?.setPlaybackSpeed(2)} />
          </Section>

          <Section title="Scale mode">
            <ActionButton title="Fit" onPress={() => playerRef.current?.setScaleMode('fit')} />
            <ActionButton title="Fill" onPress={() => playerRef.current?.setScaleMode('fill')} />
            <ActionButton title="Fill Left" onPress={() => playerRef.current?.setScaleMode('fillLeft')} />
            <ActionButton title="Fill Right" onPress={() => playerRef.current?.setScaleMode('fillRight')} />
            <ActionButton title="Fill Top" onPress={() => playerRef.current?.setScaleMode('fillTop')} />
            <ActionButton title="Fill Bottom" onPress={() => playerRef.current?.setScaleMode('fillBottom')} />
          </Section>

          <Divider styles={styles} />

          <Section title="Danger zone">
            <ActionButton
              flex
              variant="danger"
              title="Destroy (Android only)"
              disabled={Platform.OS !== 'android'}
              onPress={() => playerRef.current?.destroy()}
            />
          </Section>
        </View>

        <View style={styles.issuesCard}>
          <Text style={styles.issuesTitle}>Known issues — Android</Text>
          {KNOWN_ISSUES.map((issue) => (
            <Text key={issue} style={styles.issueItem}>
              {'•'} {issue}
            </Text>
          ))}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

function Divider({ styles }: { styles: ReturnType<typeof createStyles> }) {
  return <View style={styles.divider} />;
}

const lightColors = {
  background: '#F2F2F7',
  card: '#FFFFFF',
  border: '#E3E3E8',
  text: '#1C1C1E',
  subtext: '#6B6B70',
  primary: '#0066CC',
  primaryText: '#FFFFFF',
  secondaryBg: '#EFEFF4',
  secondaryText: '#1C1C1E',
  danger: '#D92B2B',
  dangerBg: '#FCEAEA',
  disabled: '#D9D9DE',
  disabledText: '#A1A1A6',
  warnBg: '#FFF6E5',
  warnBorder: '#F0CF8E',
};

const darkColors = {
  background: '#000000',
  card: '#1C1C1E',
  border: '#2C2C2E',
  text: '#F2F2F7',
  subtext: '#9A9AA0',
  primary: '#3B9DFF',
  primaryText: '#00142B',
  secondaryBg: '#2C2C2E',
  secondaryText: '#F2F2F7',
  danger: '#FF6B6B',
  dangerBg: '#3A1A1A',
  disabled: '#2C2C2E',
  disabledText: '#5B5B5E',
  warnBg: '#332B12',
  warnBorder: '#5C4A17',
};

function createStyles(colors: typeof lightColors) {
  return StyleSheet.create({
    safeArea: {
      flex: 1,
      backgroundColor: colors.background,
    },
    scrollContent: {
      padding: 16,
      paddingBottom: 32,
    },
    header: {
      fontSize: 22,
      fontWeight: '700',
      color: colors.text,
      textAlign: 'center',
      marginBottom: 12,
    },
    player: {
      width: '100%',
      height: 220,
      borderRadius: 12,
      overflow: 'hidden',
      backgroundColor: '#000',
    },
    caption: {
      fontSize: 13,
      color: colors.subtext,
      textAlign: 'center',
      marginTop: 10,
      marginBottom: 16,
      paddingHorizontal: 8,
    },
    card: {
      backgroundColor: colors.card,
      borderRadius: 14,
      borderWidth: 1,
      borderColor: colors.border,
      padding: 14,
      gap: 14,
    },
    section: {
      gap: 8,
    },
    sectionTitle: {
      fontSize: 12,
      fontWeight: '600',
      color: colors.subtext,
      textTransform: 'uppercase',
      letterSpacing: 0.4,
    },
    row: {
      flexDirection: 'row',
      flexWrap: 'wrap',
      gap: 8,
    },
    divider: {
      height: StyleSheet.hairlineWidth,
      backgroundColor: colors.border,
    },
    button: {
      backgroundColor: colors.secondaryBg,
      paddingVertical: 10,
      paddingHorizontal: 14,
      borderRadius: 10,
      minWidth: 64,
      alignItems: 'center',
      justifyContent: 'center',
    },
    buttonFlex: {
      flexGrow: 1,
      flexBasis: '45%',
    },
    buttonPrimary: {
      backgroundColor: colors.primary,
    },
    buttonDanger: {
      backgroundColor: colors.dangerBg,
      borderWidth: 1,
      borderColor: colors.danger,
    },
    buttonDisabled: {
      backgroundColor: colors.disabled,
      borderColor: colors.disabled,
    },
    buttonPressed: {
      opacity: 0.7,
    },
    buttonText: {
      fontSize: 14,
      fontWeight: '600',
      color: colors.secondaryText,
    },
    buttonTextPrimary: {
      color: colors.primaryText,
    },
    buttonTextDanger: {
      color: colors.danger,
    },
    buttonTextDisabled: {
      color: colors.disabledText,
    },
    issuesCard: {
      backgroundColor: colors.warnBg,
      borderWidth: 1,
      borderColor: colors.warnBorder,
      borderRadius: 14,
      padding: 14,
      marginTop: 16,
      gap: 6,
    },
    issuesTitle: {
      fontSize: 13,
      fontWeight: '700',
      color: colors.text,
      marginBottom: 2,
    },
    issueItem: {
      fontSize: 12,
      color: colors.subtext,
      lineHeight: 18,
    },
  });
}

export default Demo;
