import { render, screen } from '@testing-library/react-native';
import Home from '@/app/index';

describe('Home', () => {
  it('shows the app name and starting points', async () => {
    await render(<Home />);
    expect(screen.getByText('GrannLån')).toBeTruthy();
    expect(screen.getByText('Du får 10 poäng när du registrerar dig.')).toBeTruthy();
  });
});
