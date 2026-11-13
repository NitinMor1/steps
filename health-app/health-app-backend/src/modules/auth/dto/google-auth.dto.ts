import { IsString, IsEmail, IsOptional } from 'class-validator';

export class GoogleAuthDto {
  @IsString()
  idToken: string; // Google ID token from the mobile client

  @IsOptional()
  @IsString()
  guestId?: string; // If upgrading a guest session, send their local guest ID
}
