import { Charity } from '../types';

const PRESET_CHARITIES: Charity[] = [
  {
    id: 'red-cross',
    name: 'American Red Cross',
    description: 'Disaster relief and humanitarian aid',
    logo_url: 'https://example.com/logos/red-cross.png',
  },
  {
    id: 'wwf',
    name: 'World Wildlife Fund',
    description: 'Wildlife conservation and environmental protection',
    logo_url: 'https://example.com/logos/wwf.png',
  },
  {
    id: 'unicef',
    name: 'UNICEF',
    description: 'Children\'s rights and humanitarian aid',
    logo_url: 'https://example.com/logos/unicef.png',
  },
  {
    id: 'doctors-without-borders',
    name: 'Doctors Without Borders',
    description: 'Medical humanitarian aid worldwide',
    logo_url: 'https://example.com/logos/msf.png',
  },
  {
    id: 'habitat-humanity',
    name: 'Habitat for Humanity',
    description: 'Affordable housing for families in need',
    logo_url: 'https://example.com/logos/habitat.png',
  },
  {
    id: 'st-judes',
    name: 'St. Jude Children\'s Research Hospital',
    description: 'Pediatric treatment and research',
    logo_url: 'https://example.com/logos/st-judes.png',
  },
];

export function getCharities(): Charity[] {
  return PRESET_CHARITIES;
}

export function getCharityById(id: string): Charity | undefined {
  return PRESET_CHARITIES.find((c) => c.id === id);
}

export function isValidCharity(id: string): boolean {
  return PRESET_CHARITIES.some((c) => c.id === id);
}
